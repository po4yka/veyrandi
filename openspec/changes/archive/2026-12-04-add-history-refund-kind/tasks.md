## 1. Refund rows

- [x] 1.1 Add the kind `refund` to the row schema, the row check, the balance check, and the categories of the Mac review.
- [x] 1.2 Carry the refund kind from the history sheet into the import row purpose, and add a refund component with an expense category at approval.
- [x] 1.3 Add the refund rule to the history import skill.

## 2. Tests

- [x] 2.1 Add a stage test: a refund row is staged, is not a possible duplicate of an expense, and the balance check counts it as money in.
- [x] 2.2 Add an approval test: an expense and a refund in a planned category become an expense record and an unlinked refund record in an expense category.
- [x] 2.3 Run the package tests of the history import and of the import module, and `./tools/openspec.sh validate add-history-refund-kind --strict`.
