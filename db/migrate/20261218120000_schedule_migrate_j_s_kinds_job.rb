#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

class ScheduleMigrateJSKindsJob < ActiveRecord::Migration[8.0]
  def up
    Events::MigrateJSKindsJob.new.enqueue!(run_at: Event::Campy::J_S_CAMP_SINCE)
  end

  def down
    Delayed::Job.where("handler LIKE ?", "%MigrateJSKindsJob%").delete_all
  end
end
