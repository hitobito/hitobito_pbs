# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

module Qualis
  class MergeJsLeiterLstJob < BaseJob
    self.parameters = [:target_kind_id, :source_kind_ids, :locale]

    def initialize(target_kind_id, source_kind_ids)
      super()
      @target_kind_id = target_kind_id
      @source_kind_ids = source_kind_ids
    end

    def perform
      set_locale
      out = StringIO.new
      MergeJsLeiterLst.new(target_kind_id: @target_kind_id, source_kind_ids: @source_kind_ids,
        out: out).run
      logger.info("#{self.class.name}:\n#{out.string}")
    end
  end
end
