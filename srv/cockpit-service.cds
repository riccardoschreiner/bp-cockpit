// Service für die Fiori-App „Pflegeanträge“.
// Phase 1c: Datenmodell mit Draft. Actions (submit/approve/reject/post), Statuslogik und
// Berechtigungen folgen in Phase 1d.
using { bp.cockpit as db } from '../db/schema';

service CockpitService {

  @odata.draft.enabled
  entity ChangeRequests as projection on db.ChangeRequests {
    *,
    // Workflow- und S/4-Felder setzt nur der Server (Actions, Vorbelegen) — nie der Client
    @readonly requestNumber,
    @readonly status,
    @readonly businessPartner,
    @readonly s4ReadAt,
    @readonly s4Snapshot,
    @readonly requestedBy,
    @readonly requestedAt,
    @readonly decidedBy,
    @readonly decidedAt,
    @readonly decisionComment,
    @readonly postedAt,
  };

  @readonly entity PostingMessages as projection on db.PostingMessages;
  @readonly entity RequestTypes as projection on db.RequestTypes;
  @readonly entity RequestStatus as projection on db.RequestStatus;
  @readonly entity PartnerCategories as projection on db.PartnerCategories;
}
