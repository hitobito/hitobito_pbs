# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

module Events
  class MigrateJSKindsJob < BaseJob
    def perform
      count = events.update_all(j_s_kind: Event::Campy::J_S_KIND_CAMP) # rubocop:disable Rails/SkipsModelValidations
      logger.info("#{self.class.name}: migrated j_s_kind of #{count} events " \
                  "to #{Event::Campy::J_S_KIND_CAMP}")
    end

    private

    # A fixed point in time J_S_CAMP_SINCE keeps this job idempotent
    def events
      Event
        .where(j_s_kind: Event::Campy::LEGACY_J_S_KINDS)
        .where(id: Event::Date
                     .where("COALESCE(finish_at, start_at) >= ?", Event::Campy::J_S_CAMP_SINCE)
                     .select(:event_id))
    end
  end
end
