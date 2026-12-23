#  Copyright (c) 2012-2017, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"

describe Event::Course do
  subject do
    Fabricate(:course, kind: event_kinds(:fut))
  end

  before { is_expected.to be_valid }

  context "advisor" do
    it "is an alias for coach" do
      subject.coach_id = people(:bulei).id

      expect(subject.advisor_id).to eq(people(:bulei).id)
      subject.save!
      expect(subject.advisor).to eq(people(:bulei))
    end

    it "is not in role types" do
      expect(subject.role_types).not_to include(Event::Course::Role::Advisor)
    end

    it "has coach in role types instead" do
      expect(subject.role_types).to include(Event::Camp::Role::Coach)
    end

    it "is not in used attributes" do
      expect(subject.used_attributes).not_to include(:advisor_id)
    end

    it "has coach_id in used attributes instead" do
      expect(subject.used_attributes).to include(:coach_id)
    end
  end

  context "expected_participants" do
    it "does not accept negative values" do
      subject.expected_participants_rover_f = -33
      is_expected.not_to be_valid
    end

    it "does not accept non integer values" do
      subject.expected_participants_pio_m = 33.3
      is_expected.not_to be_valid
    end

    it "accepts any positive integer" do
      subject.expected_participants_pio_m = 42
      is_expected.to be_valid
    end

    it "responds to total_expected_participants" do
      is_expected.to respond_to :total_expected_participants
    end

    it "responds to total_expected_leading_participants" do
      is_expected.to respond_to :total_expected_leading_participants
    end
  end

  context "#j_s_kind" do
    def future_dates
      [Event::Date.new(start_at: 1.week.from_now, finish_at: 2.weeks.from_now)]
    end

    def build_course(kind, **attrs)
      Fabricate.build(:course, kind: kind, dates: future_dates, **attrs)
    end

    # Event::Course.campy_kind? caches for 15 seconds, which never pass with frozen time
    def reset_campy_kinds_cache
      Event::Course.instance_variable_set(:@campy_ids_updated_at, nil)
    end

    before { reset_campy_kinds_cache }
    after { reset_campy_kinds_cache }

    context "before introduction of J+S-Lager" do
      around { |example| travel_to(Event::Campy::J_S_CAMP_SINCE - 2.weeks) { example.run } }

      it "accepts empty value" do
        subject.j_s_kind = nil
        is_expected.to be_valid

        subject.j_s_kind = ""
        is_expected.to be_valid
      end

      %w[j_s_child j_s_youth j_s_mixed].each do |kind|
        it "accepts '#{kind}'" do
          subject.j_s_kind = kind
          is_expected.to be_valid
        end
      end

      it "does not accept 'j_s_camp'" do
        subject.j_s_kind = "j_s_camp"
        is_expected.not_to be_valid
      end

      it "does not accept any other string" do
        subject.j_s_kind = "asdf"
        is_expected.not_to be_valid
      end

      it "does not set default for new course" do
        course = build_course(event_kinds(:fut))
        course.save!
        expect(course.reload.j_s_kind).to be_nil
      end

      context "new course, not yet extended with Event::Campy" do
        def build_unextended_course(j_s_kind)
          Event::Course.new.tap do |course|
            course.assign_attributes(groups: [groups(:bund)], name: "foo", number: 1,
              kind_id: event_kinds(:fut).id, dates: future_dates, j_s_kind: j_s_kind)
          end
        end

        it "is not extended" do
          expect(build_unextended_course(nil)).not_to be_a(Event::Campy)
        end

        it "accepts former j_s_kind" do
          expect(build_unextended_course("j_s_child")).to be_valid
        end

        %w[j_s_camp asdf].each do |kind|
          it "does not accept '#{kind}'" do
            course = build_unextended_course(kind)
            expect(course).not_to be_valid
            expect(course.errors[:j_s_kind]).to be_present
          end
        end

        it "does not validate j_s_kind for non campy kind" do
          course = build_unextended_course("asdf")
          course.kind_id = event_kinds(:lpk).id
          expect(course).to be_valid
        end
      end
    end

    context "after introduction of J+S-Lager" do
      around { |example| travel_to(Event::Campy::J_S_CAMP_SINCE + 2.weeks) { example.run } }

      subject do
        Fabricate(:course, kind: event_kinds(:fut), dates: future_dates)
          .tap { |course| course.update_column(:j_s_kind, nil) }
      end

      it "accepts 'j_s_camp'" do
        subject.j_s_kind = "j_s_camp"
        is_expected.to be_valid
      end

      it "does not accept 'j_s_child'" do
        subject.j_s_kind = "j_s_child"
        is_expected.not_to be_valid
      end

      it "accepts unchanged 'j_s_child'" do
        subject.update_column(:j_s_kind, "j_s_child")
        subject.location = "Bern"
        is_expected.to be_valid
      end

      it "migrates former value on save" do
        subject.update_column(:j_s_kind, "j_s_child")
        subject.update!(location: "Bern")
        expect(subject.reload.j_s_kind).to eq "j_s_camp"
      end

      it "validates j_s_kind only once on extended course" do
        subject.j_s_kind = "asdf"
        expect(subject).not_to be_valid
        expect(subject.errors[:j_s_kind].size).to eq 1
      end

      it "does not accept former j_s_kind for new course, not yet extended" do
        course = Event::Course.new
        course.assign_attributes(groups: [groups(:bund)], name: "foo", number: 1,
          kind_id: event_kinds(:fut).id, dates: future_dates, j_s_kind: "j_s_child")
        expect(course).not_to be_a(Event::Campy)
        expect(course).not_to be_valid
        expect(course.errors[:j_s_kind]).to be_present
      end

      it "is frozen for past courses" do
        subject.dates.destroy_all
        subject.dates.create!(start_at: Time.zone.local(2026, 7, 1))
        subject.reload
        subject.j_s_kind = "j_s_camp"
        is_expected.not_to be_valid
        expect(subject.errors[:j_s_kind]).to be_present
      end

      context "default" do
        it "is set for new course" do
          course = build_course(event_kinds(:fut))
          course.save!
          expect(course.reload.j_s_kind).to eq "j_s_camp"
        end

        it "is not set for new course with explicit empty value" do
          course = build_course(event_kinds(:fut), j_s_kind: "")
          course.save!
          expect(course.reload.j_s_kind).to eq ""
        end

        it "is not set for new course with non campy kind" do
          course = build_course(event_kinds(:lpk))
          course.save!
          expect(course.reload.j_s_kind).to be_nil
        end

        it "is set when changing from a non campy to a campy kind" do
          course = build_course(event_kinds(:lpk)).tap(&:save!)
          course = Event::Course.find(course.id)
          course.update!(kind_id: event_kinds(:fut).id)
          expect(course.reload.j_s_kind).to eq "j_s_camp"
        end

        it "is not set when changing between two campy kinds" do
          other_campy = Fabricate(:event_kind, campy: true)
          reset_campy_kinds_cache
          course = Event::Course.find(subject.id)
          course.update!(kind_id: other_campy.id)
          expect(course.reload.j_s_kind).to be_nil
        end

        it "is not set for existing campy course without j_s_kind" do
          course = Event::Course.find(subject.id)
          course.update!(location: "Bern")
          expect(course.reload.j_s_kind).to be_nil
        end

        it "is not set when the kind of an existing course becomes campy" do
          course = build_course(event_kinds(:lpk)).tap(&:save!)
          event_kinds(:lpk).update!(campy: true)
          reset_campy_kinds_cache
          course = Event::Course.find(course.id)
          course.update!(location: "Bern")
          expect(course.reload.j_s_kind).to be_nil
        end
      end
    end
  end

  context "#duplicate" do
    around { |example| travel_to(Event::Campy::J_S_CAMP_SINCE) { example.run } }

    it "migrates former j_s_kind to 'j_s_camp'" do
      subject.update_column(:j_s_kind, "j_s_youth")
      expect(Event::Course.find(subject.id).duplicate.j_s_kind).to eq "j_s_camp"
    end

    it "keeps empty value" do
      subject.update_column(:j_s_kind, "")
      expect(Event::Course.find(subject.id).duplicate.j_s_kind).to eq ""
    end

    it "sets nil for non campy course" do
      course = Fabricate(:course, kind: event_kinds(:lpk))
      course.update_column(:j_s_kind, "j_s_youth")
      expect(Event::Course.find(course.id).duplicate.j_s_kind).to be_nil
    end
  end

  context "#j_s_data_sharing_acceptance_required?" do
    it "is true for campy course with j_s_kind requiring acceptance" do
      subject.j_s_kind = "j_s_camp"
      expect(subject).to be_j_s_data_sharing_acceptance_required
    end

    it "is false for non campy course with former j_s_kind" do
      course = Fabricate(:course, kind: event_kinds(:lpk))
      course.update_column(:j_s_kind, "j_s_child")
      expect(Event::Course.find(course.id)).not_to be_j_s_data_sharing_acceptance_required
    end
  end

  context "reset coach confirmed" do
    it "sets to false if changed" do
      subject.update!(coach_id: people(:bulei).id)
      subject.update!(coach_confirmed: true)

      subject.update!(coach_id: people(:al_berchtold).id)
      expect(subject.coach_confirmed).to eq false
    end

    it "keeps if unchanged" do
      subject.update!(coach_id: people(:bulei).id)
      subject.update!(coach_confirmed: true)

      subject.update!(altitude: 22)
      expect(subject.coach_confirmed).to eq true
    end
  end

  context "camp days" do
    it "counts dates without finish at as one day" do
      subject.dates.first.update!(finish_at: nil)
      expect(subject.camp_days).to eq 1
    end

    it "counts number of dates given by event date" do
      date = subject.dates.first
      finish_at = date.start_at + 5.days
      date.update!(finish_at: finish_at)
      expect(subject.camp_days).to eq 6
    end

    it "accumulates days of multiple event dates" do
      date1 = subject.dates.first
      finish_at = date1.start_at + 5.days
      date1.update!(finish_at: finish_at)
      Fabricate(:event_date,
        event: subject,
        start_at: Date.new(2019, 3, 1),
        finish_at: Date.new(2019, 3, 3))
      subject.reload

      expect(subject.camp_days).to eq 9
    end
  end

  context "camp leader checkpoints" do
    it "resetts all checkpoints to false when camp leader is changed" do
      subject.leader_id = people(:bulei).id
      subject.save!

      Event::Camp::LEADER_CHECKPOINT_ATTRS.each do |c|
        subject.update(c => true)
      end

      subject.leader_id = people(:al_schekka).id
      subject.save!

      subject.reload

      Event::Camp::LEADER_CHECKPOINT_ATTRS.each do |c|
        expect(subject.send(c)).to be false
      end
    end
  end

  context "camp application" do
    it "is not valid if camp_submitted and required value missing" do
      updates(subject)
      required_attrs_for_camp_application.each do |a, v|
        subject.reload
        subject.camp_submitted_at = Time.zone.now.to_date - 1.day
        expect(subject).to be_valid
        clear_attribute(subject, a)
        expect(subject).not_to be_valid
        expect(subject.errors.full_messages.first).to match(/muss ausgefüllt werden/)
      end
    end

    it "is valid if camp_submitted and all required values are present" do
      updates(subject)
      subject.camp_submitted_at = Time.zone.now.to_date - 1.day
      expect(subject).to be_valid
    end

    it "is valid if camp_submitted and all required values are present, without advisor security" do
      updates(subject, false)
      subject.camp_submitted_at = Time.zone.now.to_date - 1.day
      expect(subject).to be_valid
    end

    def required_attrs_for_camp_application
      advisor_attributes.merge(
        {canton: "be",
         location: "foo",
         coordinates: "42",
         altitude: "1001",
         emergency_phone: "080011",
         landlord: "georg",
         coach_confirmed: true,
         lagerreglement_applied: true,
         kantonalverband_rules_applied: true,
         j_s_rules_applied: true,
         expected_participants_pio_f: 3}
      )
    end

    def advisor_attributes
      {coach_id: Fabricate(:person).id,
       leader_id: Fabricate(:person).id}.merge(advisor_security_attributes)
    end

    def advisor_security_attributes
      {advisor_snow_security_id: [:j_s_security_snow, Fabricate(:person).id],
       advisor_mountain_security_id: [:j_s_security_mountain, Fabricate(:person).id],
       advisor_water_security_id: [:j_s_security_water, Fabricate(:person).id]}
    end

    def updates(camp, with_advisor_security = true)
      required_attrs_for_camp_application.each do |a, v|
        unless !with_advisor_security && advisor_security_attributes.include?(a)
          attrs = {}
          if v.is_a?(Array)
            attrs[v.first] = true
            attrs[a] = v.second
          else
            attrs[a] = v
          end
          camp.update!(attrs)
        end
      end
    end

    def clear_attribute(camp, attr)
      if advisor_attributes.include?(attr)
        camp.coach_confirmed = false
        person_id = camp.send(attr)
        camp.participations.find_by(participant_id: person_id,
          participant_type: Person.sti_name).destroy!
      else
        value = camp.send(attr)
        new_value = value.is_a?(TrueClass) ? false : nil
        camp.send(:"#{attr}=", new_value)
      end
    end
  end
end
