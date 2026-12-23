# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"

describe Qualis::MergeJsLeiterLstJob do
  let!(:kinder) { Fabricate(:qualification_kind, label: "J+S Leiter*in LS/T Kinder", validity: 2) }
  let!(:jugendliche) do
    Fabricate(:qualification_kind, label: "J+S Leiter*in LS/T Jugendliche", validity: 2)
  end
  let!(:target) { Fabricate(:qualification_kind, label: "J+S-Leiter*in LS/T", validity: 2) }
  let(:person) { people(:bulei) }

  subject(:job) { described_class.new }

  it "merges the qualifications and logs the result" do
    Fabricate(:qualification, person: person, qualification_kind: kinder,
      start_at: Date.new(2024, 3, 15)).update_column(:finish_at, Date.new(2028, 12, 31))
    allow(job.logger).to receive(:info)

    expect { job.perform }
      .to change { person.qualifications.where(qualification_kind: target).count }.by(1)
    expect(job.logger).to have_received(:info).with(/Created 1 J\+S-Leiter\*in LS\/T qualifications/)
  end

  it "fails if a qualification kind is missing" do
    jugendliche.update!(deleted_at: Time.zone.now)

    expect { job.perform }.to raise_error(ActiveRecord::RecordNotFound)
  end

  it "is enqueued to run on the first day after the cutoff" do
    job.enqueue!(run_at: Qualis::MergeJsLeiterLst::STARTS_AT.in_time_zone)

    expect(Delayed::Job.where("handler LIKE ?", "%MergeJsLeiterLstJob%").last.run_at)
      .to eq(Time.zone.local(2027, 1, 1))
  end
end
