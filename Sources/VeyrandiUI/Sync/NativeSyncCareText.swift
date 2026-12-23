#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    enum NativeSyncCareText {
        static let order: [NativeSyncNotice] = [
            .leftKeyRecord, .refusedKeyRecord, .zoneKeyRecordMissing, .otherZoneKeyRecord, .keyRecordNotWritten,
            .manyCopies, .listFull, .manyDevices,
        ]
        static let writable: Set<NativeSyncNotice> = [
            .leftKeyRecord, .refusedKeyRecord, .zoneKeyRecordMissing, .otherZoneKeyRecord, .keyRecordNotWritten,
        ]
        static var appleAccount: LocalizedStringKey {
            """
            Only your Apple Account stops a removed device: sign out of iCloud on it, or change the password and \
            remove it from the device list.
            """
        }
        static var otherCopy: LocalizedStringKey {
            """
            iCloud holds another copy of this book that does not continue the copy of this device. A device that \
            you removed can be in it. This device does not move to it. Does one of your devices show this copy \
            check in Show recovery kit?
            """
        }
        static var joining: LocalizedStringKey {
            """
            Do this on one device only. Select each device that you removed on any device, even a long time ago. \
            Then enter the new kit code on each other device, and destroy the kit of the other copy.
            """
        }
        static var startAgain: LocalizedStringKey {
            """
            This device forgets each recovery kit of this book that it held. After that it accepts each kit, \
            also an old kit that a removed device holds. Use it only when this device cannot join the current \
            copy, and then join with the newest kit.
            """
        }
        static var limits: LocalizedStringKey {
            """
            The removed device keeps the records that it already has. Each other device needs the kit code of \
            the new kit. Only your Apple Account stops the writes of a removed device: sign out of iCloud on it, \
            or change the password and remove it from the device list. Do this first when a removal does not \
            complete. In a shared book, sharing stops, and you invite the members again.
            """
        }
        static var noSignal: LocalizedStringKey {
            """
            The other devices got no signal. A device stops when it finds its new kit or finds its copy gone. \
            Until you enter the kit code on it, it can use the old copy, which the removed device reads.
            """
        }
        static var selection: LocalizedStringKey {
            """
            Select each device that you do not recognize. Compare the 16 characters of each device that stays \
            with the sync settings on that device.
            """
        }

        static func notice(_ notice: NativeSyncNotice) -> LocalizedStringKey {
            switch notice {
            case .leftKeyRecord:
                """
                The iCloud key record is that of an earlier copy. Another device changed it. A device without \
                the kit code can still use the earlier copy.
                """
            case .refusedKeyRecord:
                """
                The iCloud key record is one that you refused. Another device changed it. A device without the \
                kit code can still use an earlier copy.
                """
            case .zoneKeyRecordMissing: "The key record of this copy is missing in iCloud. Another device deleted it."
            case .otherZoneKeyRecord: "The key record of this copy in iCloud is different. Another device changed it."
            case .keyRecordNotWritten: "This device could not write its key record. Another device is changing it."
            case .manyCopies: "iCloud holds many copies of this book. This device reads them over several syncs."
            case .listFull:
                "This device already keeps the maximum number of earlier kits and copies. It adds no more of them."
            case .manyDevices: "This copy holds too many device records. This device adds no more of them."
            case .otherCopy: "iCloud holds another copy of this book."
            }
        }

        static func reason(_ reason: NativeSyncStop.Reason) -> LocalizedStringKey {
            switch reason {
            case .otherKeyRecord: "iCloud holds the key record of another copy of this book."
            case .preparing: "iCloud holds the key record of a copy that is not complete."
            case .retired: "iCloud holds the key record of a deleted copy."
            case .undecodable: "iCloud holds a key record that this device cannot read."
            case .noKeyRecord: "iCloud holds no key record of this book."
            case .zoneMissing: "The iCloud copy of this device is missing."
            case .laterGrant: "Another copy in iCloud holds a new kit for this device."
            }
        }
    }
#endif
