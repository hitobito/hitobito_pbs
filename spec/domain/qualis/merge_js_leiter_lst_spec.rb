# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"

describe Qualis::MergeJsLeiterLst do
  let!(:kinder) { Fabricate(:qualification_kind, label: "J+S Leiter*in LS/T Kinder", validity: 2) }
  let!(:jugendliche) do
    Fabricate(:qualification_kind, label: "J+S Leiter*in LS/T Jugendliche", validity: 2)
  end
  let!(:target) { Fabricate(:qualification_kind, label: "J+S-Leiter*in LS/T", validity: 2) }
  let(:person) { people(:bulei) }
  let(:cutoff) { Date.new(2026, 12, 31) }

  subject(:task) { described_class.new(dry_run: dry_run) }

  let(:dry_run) { false }

  describe ".find_kind" do
    it "finds the kinds by their german label" do
      expect(described_class.find_kind(described_class::TARGET_KIND)).to eq(target)
      expect(described_class::SOURCE_KINDS.map { |pattern| described_class.find_kind(pattern) })
        .to eq([kinder, jugendliche])
    end

    it "ignores case, punctuation, spaces and gender suffix" do
      target.update!(label: "j+s leiterin ls-t")
      kinder.update!(label: "J+S-Leiter LS/T Kindersport")

      expect(described_class.find_kind(described_class::TARGET_KIND)).to eq(target)
      expect(described_class.find_kind(described_class::SOURCE_KINDS.first)).to eq(kinder)
    end

    it "ignores deleted kinds" do
      Fabricate(:qualification_kind, label: "J+S Leiter*in LS/T", deleted_at: 1.day.ago)

      expect(described_class.find_kind(described_class::TARGET_KIND)).to eq(target)
    end

    it "fails if no kind matches" do
      target.update!(label: "J+S Leiter*in")

      expect { described_class.find_kind(described_class::TARGET_KIND) }
        .to raise_error(ActiveRecord::RecordNotFound, /found \[\]/)
    end

    it "fails if several kinds match" do
      Fabricate(:qualification_kind, label: "J+S Leiter LS/T")

      expect { described_class.find_kind(described_class::TARGET_KIND) }
        .to raise_error(ActiveRecord::RecordNotFound, /J\+S Leiter LS\/T/)
    end
  end

  it "converts a still valid qualification, preserving expiry, origin and qualified_at" do
    old = create_quali(kinder, start_at: Date.new(2024, 3, 15), finish_at: Date.new(2028, 12, 31),
      origin: "Basiskurs Wolfsstufe 2024", qualified_at: Date.new(2024, 3, 22))

    expect { task.run }.to change { target_qualifications.count }.by(1)

    quali = target_qualifications.first
    expect(quali.start_at).to eq(Date.new(2027, 1, 1))
    expect(quali.finish_at).to eq(Date.new(2028, 12, 31))
    expect(quali.origin).to eq("Basiskurs Wolfsstufe 2024")
    expect(quali.qualified_at).to eq(Date.new(2024, 3, 22))
    expect(old.reload.finish_at).to eq(cutoff)
  end

  it "preserves unlimited validity" do
    old = create_quali(kinder, finish_at: nil)

    task.run

    expect(target_qualifications.first.finish_at).to be_nil
    expect(old.reload.finish_at).to eq(cutoff)
  end

  it "carries over the event participation" do
    participation = event_participations(:top_leader)
    create_quali(kinder, event_participation: participation)

    task.run

    expect(target_qualifications.first.event_participation).to eq(participation)
  end

  it "ignores expired qualifications that are no longer reactivatable" do
    old = create_quali(kinder, finish_at: Date.new(2025, 12, 31))

    expect { task.run }.not_to change { Qualification.count }
    expect(old.reload.finish_at).to eq(Date.new(2025, 12, 31))
  end

  context "with reactivatable source kinds" do
    before do
      [kinder, jugendliche, target].each { |kind| kind.update!(reactivateable: 1000) }
    end

    it "converts an expired qualification into one valid on its last day only" do
      old = create_quali(kinder, start_at: Date.new(2010, 5, 1), finish_at: Date.new(2012, 12, 31),
        origin: "Basiskurs Wolfsstufe 2010", qualified_at: Date.new(2010, 5, 8))

      expect { task.run }.to change { target_qualifications.count }.by(1)

      quali = target_qualifications.first
      expect(quali.start_at).to eq(Date.new(2012, 12, 31))
      expect(quali.finish_at).to eq(Date.new(2012, 12, 31))
      expect(quali.origin).to eq("Basiskurs Wolfsstufe 2010")
      expect(quali.qualified_at).to eq(Date.new(2010, 5, 8))
      expect(quali).to be_reactivateable(Date.new(2027, 6, 1))
      expect(old.reload.finish_at).to eq(Date.new(2012, 12, 31))
    end

    it "uses the latest of several expired qualifications" do
      create_quali(kinder, finish_at: Date.new(2012, 12, 31), origin: "Wolfsstufe")
      create_quali(jugendliche, finish_at: Date.new(2015, 12, 31), origin: "Pfadistufe")

      task.run

      quali = target_qualifications.first
      expect(quali.start_at).to eq(Date.new(2015, 12, 31))
      expect(quali.origin).to eq("Pfadistufe")
    end

    it "prefers a qualification valid beyond the cutoff over an expired one" do
      create_quali(kinder, finish_at: Date.new(2015, 12, 31), origin: "Wolfsstufe")
      create_quali(jugendliche, finish_at: Date.new(2028, 12, 31), origin: "Pfadistufe")

      task.run

      quali = target_qualifications.first
      expect(quali.start_at).to eq(Date.new(2027, 1, 1))
      expect(quali.finish_at).to eq(Date.new(2028, 12, 31))
      expect(quali.origin).to eq("Pfadistufe")
    end
  end

  it "ignores qualifications starting after the cutoff" do
    create_quali(kinder, start_at: Date.new(2027, 3, 1), finish_at: Date.new(2029, 12, 31))

    expect { task.run }.not_to change { Qualification.count }
  end

  it "ignores other qualification kinds" do
    other = Fabricate(:qualification_kind, label: "Irgendwas", validity: 2)
    old = create_quali(other, finish_at: Date.new(2028, 12, 31))

    expect { task.run }.not_to change { Qualification.count }
    expect(old.reload.finish_at).to eq(Date.new(2028, 12, 31))
  end

  context "holding both source kinds" do
    it "creates a single qualification with the latest expiry and its origin" do
      early = create_quali(kinder, finish_at: Date.new(2027, 12, 31), origin: "Wolfsstufe")
      late = create_quali(jugendliche, finish_at: Date.new(2028, 12, 31), origin: "Pfadistufe")

      expect { task.run }.to change { target_qualifications.count }.by(1)

      quali = target_qualifications.first
      expect(quali.finish_at).to eq(Date.new(2028, 12, 31))
      expect(quali.origin).to eq("Pfadistufe")
      expect(early.reload.finish_at).to eq(cutoff)
      expect(late.reload.finish_at).to eq(cutoff)
    end

    it "prefers the unlimited qualification" do
      create_quali(kinder, finish_at: Date.new(2028, 12, 31), origin: "Wolfsstufe")
      create_quali(jugendliche, finish_at: nil, origin: "Pfadistufe")

      task.run

      quali = target_qualifications.first
      expect(quali.finish_at).to be_nil
      expect(quali.origin).to eq("Pfadistufe")
    end
  end

  it "logs how many qualifications it creates and ends, not how many it looked at" do
    create_quali(kinder, finish_at: Date.new(2027, 12, 31))
    create_quali(jugendliche, finish_at: cutoff)

    expect { task.run }.to output(/Creating 1 .* from 2 reactivatable .*Ending 1 /m).to_stdout
  end

  it "logs how many created qualifications are valid from the next year and how many end before" do
    create_quali(kinder, finish_at: Date.new(2027, 12, 31))
    create_quali(jugendliche, person: people(:al_schekka), finish_at: cutoff)

    expect { task.run }
      .to output(/Creating 2 .*: 1 valid from 2027-01-01, 1 ending on or before 2026-12-31/)
      .to_stdout
  end

  it "converts a qualification ending on the cutoff into one valid on the cutoff only" do
    old = create_quali(kinder, finish_at: cutoff)

    expect { task.run }.to output(/Ending 0 /).to_stdout

    quali = target_qualifications.first
    expect(quali.start_at).to eq(cutoff)
    expect(quali.finish_at).to eq(cutoff)
    expect(old.reload.finish_at).to eq(cutoff)
  end

  it "can be run twice without creating a second qualification" do
    create_quali(kinder, finish_at: Date.new(2028, 12, 31))
    task.run

    expect { task.run }.not_to change { Qualification.count }
    expect(target_qualifications.first.finish_at).to eq(Date.new(2028, 12, 31))
  end

  context "with versioning", versioning: true do
    it "keeps a version of the ended and the created qualification" do
      old = create_quali(kinder, finish_at: Date.new(2028, 12, 31))

      task.run

      expect(old.versions.last.changeset["finish_at"]).to eq([Date.new(2028, 12, 31), cutoff])
      expect(target_qualifications.first.versions.last.changeset["finish_at"].last)
        .to eq(Date.new(2028, 12, 31))
    end
  end

  context "dry run" do
    let(:dry_run) { true }

    it "writes nothing" do
      old = create_quali(kinder, finish_at: Date.new(2028, 12, 31))

      expect { task.run }.not_to change { Qualification.count }
      expect(old.reload.finish_at).to eq(Date.new(2028, 12, 31))
    end
  end

  private

  def target_qualifications
    person.qualifications.where(qualification_kind: target)
  end

  def create_quali(kind, start_at: Date.new(2024, 3, 15), finish_at: Date.new(2028, 12, 31),
    person: self.person, **attrs)
    Fabricate(:qualification, person: person, qualification_kind: kind, start_at: start_at,
      **attrs).tap { |quali| quali.update_column(:finish_at, finish_at) }
  end
end
