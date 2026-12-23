# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

module Qualis
  class MergeJsLeiterLstJob < BaseJob
    def perform
      out = StringIO.new
      MergeJsLeiterLst.new(out: out).run
      logger.info("#{self.class.name}:\n#{out.string}")
    end
  end
end
