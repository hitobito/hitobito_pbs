# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

module Qualis
  # Merges the J+S Leiter*in LS/T Kinder and Jugendliche qualifications into the single
  # J+S Leiter*in LS/T qualification (pbs#482), keeping origin and participation:
  # - qualifications valid beyond the cutoff date end on it, and the new one starts the day
  #   after, keeping their expiry.
  # - qualifications ending on or before the cutoff date but still reactivatable get a new one
  #   valid on their last day only, so that it can be prolonged like the old one.
  class MergeJsLeiterLst
    CUTOFF = Date.new(2026, 12, 31)
    STARTS_AT = CUTOFF + 1.day

    TARGET_KIND = /\Ajsleiterlst\z/
    SOURCE_KINDS = [/\Ajsleiterlstkinder/, /\Ajsleiterlstjugend/].freeze

    # The ids differ between environments, so the kinds are identified by their label,
    # ignoring case, punctuation, spaces and gender suffix.
    def self.normalize_label(label)
      label.downcase.gsub(/[^a-z]/, "").sub("leiterin", "leiter")
    end

    def self.find_kind(pattern)
      kinds = QualificationKind.without_deleted.includes(:translations).select do |kind|
        kind.translations.any? do |translation|
          translation.locale.to_s == "de" && normalize_label(translation.label).match?(pattern)
        end
      end
      return kinds.first if kinds.one?

      raise ActiveRecord::RecordNotFound,
        "Expected one qualification kind matching #{pattern.inspect}, " \
        "found #{kinds.map { |kind| "#{kind.id} #{kind.label}" }.inspect}"
    end

    def initialize(dry_run: false, out: $stdout)
      @target_kind = self.class.find_kind(TARGET_KIND)
      @source_kinds = SOURCE_KINDS.map { |pattern| self.class.find_kind(pattern) }
      @dry_run = dry_run
      @out = out
    end

    def run
      Qualification.transaction do
        say("Dry run, all changes will be rolled back") if @dry_run
        say("Merging #{kind_names(@source_kinds)} into #{kind_names([@target_kind])}")
        reactivatable = reactivatable_sources
        created = convert(reactivatable)
        ended = end_on_cutoff(reactivatable)
        say("Created #{created} #{@target_kind.label} qualifications, " \
            "ended #{ended} #{source_labels} on #{CUTOFF}")
        raise ActiveRecord::Rollback if @dry_run
      end
    end

    private

    def source_labels
      @source_kinds.map(&:label).join(" / ")
    end

    def kind_names(kinds)
      kinds.map { |kind| "#{kind.label} (#{kind.id})" }.join(" / ")
    end

    def reactivatable_sources
      Qualification
        .where(qualification_kind_id: @source_kinds.map(&:id))
        .reactivateable(CUTOFF)
        .to_a
    end

    def convert(reactivatable)
      sources = per_person(reactivatable).values
      continued, expired = sources.partition { |source| valid_beyond_cutoff?(source) }
      say_with_time("Creating #{sources.size} #{@target_kind.label} qualifications from " \
                    "#{reactivatable.size} reactivatable #{source_labels}: " \
                    "#{continued.size} valid from #{STARTS_AT}, " \
                    "#{expired.size} ending on or before #{CUTOFF}") do
        sources.each { |source| create(source) }
        sources.size
      end
    end

    # One qualification per person, as the two kinds become a single one. People that
    # already hold the target are skipped.
    def per_person(reactivatable)
      people_with_target = Qualification
        .where(qualification_kind_id: @target_kind.id).pluck(:person_id).to_set
      reactivatable
        .reject { |quali| people_with_target.include?(quali.person_id) }
        .group_by(&:person_id)
        .transform_values { |qualis| latest(qualis) }
    end

    def latest(qualis)
      qualis.find { |quali| quali.finish_at.nil? } || qualis.max_by(&:finish_at)
    end

    # update_attribute skips the validation recomputing finish_at from the kind's validity,
    # but still writes a PaperTrail version.
    def create(source)
      Qualification.create!(person_id: source.person_id,
        qualification_kind: @target_kind,
        start_at: valid_beyond_cutoff?(source) ? STARTS_AT : source.finish_at,
        qualified_at: source.qualified_at,
        origin: source.origin,
        event_participation_id: source.event_participation_id)
        .update_attribute(:finish_at, source.finish_at) # rubocop:disable Rails/SkipsModelValidations
    end

    def valid_beyond_cutoff?(quali)
      quali.finish_at.nil? || quali.finish_at > CUTOFF
    end

    def end_on_cutoff(reactivatable)
      too_late = reactivatable.select { |quali| valid_beyond_cutoff?(quali) }
      say_with_time("Ending #{too_late.size} #{source_labels} on #{CUTOFF}") do
        too_late.each { |quali| quali.update_attribute(:finish_at, CUTOFF) } # rubocop:disable Rails/SkipsModelValidations
        too_late.size
      end
    end

    def say_with_time(message)
      say(message)
      result = nil
      elapsed = ActiveSupport::Benchmark.realtime { result = yield }
      say("%.4fs" % elapsed, true)
      say("#{result} rows", true) if result.is_a?(Integer)
      result
    end

    def say(message, subitem = false)
      @out.puts "#{subitem ? "   ->" : "--"} #{message}"
    end
  end
end
