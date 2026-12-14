import Foundation
import Testing
import VeyrandiCore

struct CalculationArithmeticTests {
    @Test func dimensionalRatioAndExplicitCurrencyConversionKeepTheirBases() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let ratioID = try CalculationStepID("ratio")
        let resultID = try CalculationStepID("result")
        let money = ExactQuantity(value: ExactRational(ExactDecimal(integer: 24)), unit: .money(.eur))
        let hours = ExactQuantity(value: ExactRational(ExactDecimal(integer: 3)), unit: .duration(.hour))
        let twiceHours = ExactQuantity(value: ExactRational(ExactDecimal(integer: 6)), unit: .duration(.hour))
        let program = try CalculationProgram(
            formula: "hourly equivalent",
            instructions: [
                CalculationInstruction(
                    id: ratioID, operation: .ratio(.literal(.quantity(money)), .literal(.quantity(hours)))),
                CalculationInstruction(
                    id: resultID, operation: .applyRatio(.step(ratioID), .literal(.quantity(twiceHours)))),
            ], output: .step(resultID))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
        #expect(
            evaluation.output
                == .quantity(ExactQuantity(value: ExactRational(ExactDecimal(integer: 48)), unit: .money(.eur))))
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "manual", date: fixture.day))
        let source = CalculationOperand.literal(
            .quantity(
                ExactQuantity(value: ExactRational(ExactDecimal(integer: 10)), unit: .money(.usd))))
        let instruction = CalculationInstruction(
            id: resultID, operation: .convertMoney(source, rate: .literal(.rate(rate))))
        let conversion = try CalculationProgram(
            formula: "convert", instructions: [instruction], output: .step(resultID))
        let converted = try CalculationEvaluator.execute(
            program: conversion, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
        #expect(
            converted.output
                == .quantity(ExactQuantity(value: ExactRational(ExactDecimal(integer: 9)), unit: .money(.eur))))
        #expect(converted.trace[0].operands[1] == .rate(rate))
    }

    @Test func currenciesAndZeroDivisionFailAtThePublicBoundary() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let step = try CalculationStepID("result")
        let euro = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .money(.eur))))
        let dollar = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .money(.usd))))
        let mixed = try CalculationProgram(
            formula: "mixed", instructions: [CalculationInstruction(id: step, operation: .add(euro, dollar))],
            output: .step(step))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try CalculationEvaluator.execute(
                program: mixed, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        let zero = CalculationOperand.literal(.quantity(ExactQuantity(value: .zero, unit: .scalar)))
        let divide = try CalculationProgram(
            formula: "zero", instructions: [CalculationInstruction(id: step, operation: .divideByScalar(euro, zero))],
            output: .step(step))
        #expect(throws: (any Error).self) {
            try CalculationEvaluator.execute(
                program: divide, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        let wrongOutput = try CalculationProgram(formula: "wrong currency", instructions: [], output: dollar)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try CalculationEvaluator.execute(
                program: wrongOutput, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
    }

    @Test func conversionOperandsFailWithTheirOwnError() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let step = try CalculationStepID("result")
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "manual", date: fixture.day))
        let dollars = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .money(.usd))))
        let euros = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .money(.eur))))
        let scalar = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .scalar)))
        func run(_ amount: CalculationOperand, _ rateOperand: CalculationOperand) throws -> CalculationEvaluation {
            let program = try CalculationProgram(
                formula: "convert",
                instructions: [CalculationInstruction(id: step, operation: .convertMoney(amount, rate: rateOperand))],
                output: .step(step))
            return try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        #expect(throws: DomainValidationError.invalidValue("money operand")) {
            try run(scalar, .literal(.rate(rate)))
        }
        #expect(throws: DomainValidationError.invalidValue("rate operand")) {
            try run(dollars, .literal(.label("0.9")))
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try run(euros, .literal(.rate(rate)))
        }
    }
}
