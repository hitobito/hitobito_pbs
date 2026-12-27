#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

class ScheduleMergeJsLeiterLstJob < ActiveRecord::Migration[8.0]
  def up
    Qualis::MergeJsLeiterLstJob.new
      .enqueue!(run_at: Qualis::MergeJsLeiterLst::STARTS_AT.in_time_zone)
  end

  def down
    Delayed::Job.where("handler LIKE ?", "%MergeJsLeiterLstJob%").delete_all
  end
end
