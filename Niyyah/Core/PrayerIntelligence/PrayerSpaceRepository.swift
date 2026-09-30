import Foundation

enum PrayerSpaceRepositoryError: Error, Equatable {
    /// The store could not be reached. Transient: worth retrying, never worth reporting as "there
    /// is nowhere to pray near you".
    case unavailable
    /// The store is not configured in this build — no container entitlement, no schema. Distinct
    /// from `unavailable` because it is a build problem, not a network one.
    case notConfigured
}

/// Where Rahmah's own prayer-space records come from.
///
/// The point of this protocol is that nothing above it knows about CloudKit. `CKRecord`, `CKQuery`
/// and `CKContainer` appear in exactly one file in the codebase, behind this boundary, so moving the
/// store to Postgres, Supabase or anything else later is a new conformance and a changed
/// construction site — not a rewrite of Prayer Intelligence.
///
/// ## Why this returns *candidates*
///
/// `radiusMeters` is a hint, not a contract. Apple's own `CKQuery` documentation states that
/// "Location indexes have a resolution of no less than 10 km", so a CloudKit store physically
/// cannot enforce a 3 km circle — a 3 km query returns rows from roughly a 10 km neighbourhood.
/// Rather than pretend otherwise, the protocol says so in its name: implementations return
/// candidates, and `RahmahPrayerSpaceProvider` does the precise distance filtering and the ordering.
/// An implementation backed by PostGIS could filter exactly and would simply return fewer
/// candidates; nothing above it needs to change.
///
/// ## Recorded for a future milestone: writes need an account
///
/// This protocol is read-only, and deliberately so while the store is CloudKit's public database.
/// Public-database **reads** work with no active iCloud account, which is why a seed can be shown to
/// everybody. Public-database **writes require an authenticated iCloud account**.
///
/// So "I prayed here today" and "Add prayer space" cannot be designed on the assumption that every
/// Rahmah user can contribute. Before either is built, a decision is needed between:
///
/// 1. requiring an active iCloud account to contribute, accepting that some users cannot; or
/// 2. moving community writes to Rahmah's own backend, where the contribution rules are Rahmah's.
///
/// Nothing in this milestone depends on the answer. It is recorded here because this is the file
/// somebody will open when they come to add a write verb, and the constraint is easy to discover
/// too late.
protocol PrayerSpaceRepository: Sendable {

    /// Seeded spaces plausibly within `radiusMeters` of a point — see the note above on why this is
    /// approximate. Order is not guaranteed.
    func candidates(near coordinates: Coordinates, radiusMeters: Int) async throws -> [SeededPrayerSpace]
}
