import Foundation
import SwiftData

struct BackupRestore {
    let backup: Backup
    let context: ModelContext
    let defaults: UserDefaults
    private var summary = ImportSummary(source: .backup)
    private var days: [UUID: [PlanDay]] = [:]
    private var sets: [UUID: [[LoggedSet]]] = [:]
    private var restoredWorkoutIDs: [UUID] = []

    init(backup: Backup, context: ModelContext, defaults: UserDefaults = .standard) {
        self.backup = backup
        self.context = context
        self.defaults = defaults
    }

    mutating func run() throws -> ImportSummary {
        let hadHistory =
            try context.fetchCount(FetchDescriptor<Workout>()) > 0
            || context.fetchCount(FetchDescriptor<PersonalRecord>()) > 0
        try restoreProfile()
        try restoreCustomExercises()
        try restorePlans()
        try restoreWorkouts()
        let recordsBefore = try context.fetchCount(FetchDescriptor<PersonalRecord>())
        if hadHistory {
            try deriveRecords()
        } else {
            restoreRecordsAsWritten()
        }
        summary.recordsAdded = max(0, try context.fetchCount(FetchDescriptor<PersonalRecord>()) - recordsBefore)
        try context.save()
        let pending = PendingHealthDeletes(defaults: defaults)
        for id in restoredWorkoutIDs { pending.forgetDeleted(id) }
        return summary
    }

    private mutating func restoreProfile() throws {
        guard let saved = backup.profile else { return }
        let profile: Profile
        if let existing = try Profile.canonical(in: context) {
            profile = existing
            summary.profile = .kept
            if let kit = saved.plates { restoreKit(kit, intoExisting: profile) }
        } else {
            profile = Profile()
            saved.apply(to: profile)
            if let kit = saved.plates { restoreKit(kit, intoNew: profile) }
            context.insert(profile)
            summary.profile = .added
        }
        var known = (profile.bodyweights ?? []).map(BodyweightBackup.init)
        for entry in saved.bodyweights ?? [] {
            if known.contains(where: entry.matches) {
                summary.bodyweights.skipped += 1
            } else {
                profile.bodyweights?.append(entry.model())
                known.append(entry)
                summary.bodyweights.added += 1
            }
        }
    }

    /// A file's kit can hold what the plate maths can't use. Repair those fields and keep the rest
    /// of the kit.
    private mutating func repaired(_ kit: PlateInventory) -> PlateInventory {
        let restored = kit.repairedForRestore()
        summary.plateKitRepaired = restored.repaired
        return restored.kit
    }

    /// The new profile already holds the file's own bar weight, which a restore gives back as
    /// written. It follows the kit's bar when the repair changed that bar, or when the file's own
    /// copy is a weight the setup screen wouldn't take, which counts as a repair too.
    private mutating func restoreKit(_ kit: PlateInventory, intoNew profile: Profile) {
        let restored = repaired(kit)
        profile.plates = restored
        let ownCopyIsReal = PlateInventory.accepts(kg: profile.barbellKg)
        if restored.barKg != kit.barKg || !ownCopyIsReal {
            profile.barbellKg = restored.barKg
            if !ownCopyIsReal { summary.plateKitRepaired = true }
        }
    }

    /// A person moving phones gets their kit; a kit someone changed on this device stays. A device
    /// kit counts as untouched when it is the commercial-gym preset in its own unit, whatever the
    /// locale is now. The kits are compared as a restore would leave them, so a repair alone is
    /// never a difference. The profile's bar weight follows the kit it is given.
    private mutating func restoreKit(_ kit: PlateInventory, intoExisting profile: Profile) {
        let device = profile.plates
        if device == PlateInventory(.commercialGym, system: device.system) {
            let restored = repaired(kit)
            guard restored != device else { return }
            profile.setPlates(restored)
            summary.plateKitApplied = true
        } else if kit.repairedForRestore().kit != device.repairedForRestore().kit {
            summary.plateKitKept = true
        }
    }

    private mutating func restoreCustomExercises() throws {
        var known = Set(try context.fetch(FetchDescriptor<CustomExercise>()).map(\.exerciseID))
        for saved in backup.customExercises {
            if known.insert(saved.exerciseID).inserted {
                context.insert(saved.model())
                summary.customExercises.added += 1
            } else {
                summary.customExercises.skipped += 1
            }
        }
    }

    private mutating func restorePlans() throws {
        let existing = try context.fetch(FetchDescriptor<Plan>())
        var known = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var hasActive = existing.contains(where: \.isActive)
        for saved in backup.plans {
            if let plan = known[saved.id] {
                days[saved.id] = Self.unchangedDays(of: plan, since: saved)
                summary.plans.skipped += 1
                continue
            }
            let (plan, planDays) = saved.model()
            // Only one plan is active at a time, and the one already here wins.
            if hasActive { plan.isActive = false }
            hasActive = hasActive || plan.isActive
            context.insert(plan)
            known[saved.id] = plan
            days[saved.id] = planDays
            summary.plans.added += 1
        }
    }

    /// The days of a plan already in the store, lined up with the backup's. `nil` once the plan
    /// has been edited, so workouts don't attach to the wrong day.
    private static func unchangedDays(of plan: Plan, since saved: PlanBackup) -> [PlanDay]? {
        let current = plan.backupDays
        let same =
            current.count == saved.days.count
            && zip(current, saved.days).allSatisfy { $0.week == $1.week && $0.weekday == $1.weekday }
        return same ? current : nil
    }

    private mutating func restoreWorkouts() throws {
        var known = Set(try context.fetch(FetchDescriptor<Workout>()).map(\.id))
        for saved in backup.workouts {
            guard known.insert(saved.id).inserted else {
                summary.workouts.skipped += 1
                continue
            }
            let planDay = saved.planDay.flatMap { ref in days[ref.plan].flatMap(ref.day(in:)) }
            let (workout, workoutSets) = saved.model(planDay: planDay)
            context.insert(workout)
            sets[saved.id] = workoutSets
            restoredWorkoutIDs.append(saved.id)
            summary.workouts.added += 1
            summary.setsAdded += workoutSets.joined().count
        }
    }

    /// Into an empty history the backup's records go back exactly as they were.
    private func restoreRecordsAsWritten() {
        for saved in backup.records {
            context.insert(saved.model(set: saved.set.flatMap { sets[$0.workout].flatMap($0.set(in:)) }))
        }
    }

    /// Records depend on every set of an exercise, so into an existing history they're derived again.
    private func deriveRecords() throws {
        guard summary.workouts.added > 0 else { return }
        let library = try ExerciseLibrary.bundled.addingCustomExercises(in: context)
        try RecordBook(context: context, library: library).recomputeAll()
    }
}
