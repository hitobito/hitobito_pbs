# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"

describe Events::MigrateJSKindsJob do
  subject(:job) { described_class.new }

  def camp(j_s_kind, start_at, finish_at = nil)
    Fabricate(:pbs_camp, dates: [Event::Date.new(start_at:, finish_at:)])
      .tap { |camp| camp.update_column(:j_s_kind, j_s_kind) }
  end

  let(:j_s_camp_since) { Event::Campy::J_S_CAMP_SINCE }

  %w[j_s_child j_s_youth j_s_mixed].each do |kind|
    it "migrates #{kind} of camp ending after introduction of J+S-Lager" do
      event = camp(kind, j_s_camp_since + 1.month, j_s_camp_since + 1.month + 1.week)
      expect { job.perform }.to change { event.reload.j_s_kind }.from(kind).to("j_s_camp")
    end
  end

  it "migrates camp starting after introduction of J+S-Lager without finish_at" do
    event = camp("j_s_child", j_s_camp_since)
    expect { job.perform }.to change { event.reload.j_s_kind }.to("j_s_camp")
  end

  it "migrates camp spanning the introduction of J+S-Lager" do
    event = camp("j_s_child", Time.zone.local(2026, 12, 27), Time.zone.local(2027, 1, 3))
    expect { job.perform }.to change { event.reload.j_s_kind }.to("j_s_camp")
  end

  it "migrates camp with one of several dates after introduction of J+S-Lager" do
    event = camp("j_s_mixed", Time.zone.local(2026, 10, 1), Time.zone.local(2026, 10, 5))
    event.dates.create!(start_at: Time.zone.local(2027, 3, 1))
    expect { job.perform }.to change { event.reload.j_s_kind }.to("j_s_camp")
  end

  it "migrates campy course ending after introduction of J+S-Lager" do
    course = Fabricate(:course, kind: event_kinds(:fut),
      dates: [Event::Date.new(start_at: j_s_camp_since + 1.month)])
    course.update_column(:j_s_kind, "j_s_youth")
    expect { job.perform }.to change { course.reload.j_s_kind }.to("j_s_camp")
  end

  it "does not migrate camp ending before introduction of J+S-Lager" do
    event = camp("j_s_child", Time.zone.local(2026, 12, 20), Time.zone.local(2026, 12, 31, 23, 59))
    expect { job.perform }.not_to change { event.reload.j_s_kind }
  end

  [nil, "", "j_s_camp"].each do |kind|
    it "does not touch camp with #{kind.inspect}" do
      event = camp(kind, j_s_camp_since + 1.month)
      expect { job.perform }.not_to change { event.reload.j_s_kind }
    end
  end

  it "is idempotent" do
    future = camp("j_s_child", j_s_camp_since + 1.month)
    past = camp("j_s_youth", j_s_camp_since - 1.month)

    travel_to(j_s_camp_since + 1.year) do
      2.times { job.perform }
    end

    expect(future.reload.j_s_kind).to eq "j_s_camp"
    expect(past.reload.j_s_kind).to eq "j_s_youth"
  end
end
