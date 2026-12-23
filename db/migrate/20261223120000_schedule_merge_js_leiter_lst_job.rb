#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

class ScheduleMergeJsLeiterLstJob < ActiveRecord::Migration[8.0]
  J_S_LEITER_LST_ID = 53
  J_S_LEITER_LST_KINDER_ID = 24
  J_S_LEITER_LST_JUGENDLICHE_ID = 23

  def up
    if qualification_kinds_present?
      Qualis::MergeJsLeiterLstJob
        .new(J_S_LEITER_LST_ID, [J_S_LEITER_LST_KINDER_ID, J_S_LEITER_LST_JUGENDLICHE_ID])
        .enqueue!(run_at: Qualis::MergeJsLeiterLst::STARTS_AT.in_time_zone)
    else
      say "J+S Leiter*in LS/T qualification kinds not found, merge job not scheduled"
    end
  end

  def down
    Delayed::Job.where("handler LIKE ?", "%MergeJsLeiterLstJob%").delete_all
  end

  private

  def qualification_kinds_present?
    ids = [J_S_LEITER_LST_ID, J_S_LEITER_LST_KINDER_ID, J_S_LEITER_LST_JUGENDLICHE_ID]
    kinds = QualificationKind.includes(:translations).where(id: ids)
    I18n.with_locale(:de) do
      kinds.size == ids.size && kinds.all? { |kind| kind.label.to_s.include?("LS/T") }
    end
  end
end
