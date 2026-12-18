#  Copyright (c) 2012-2021, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"

describe EventsController, type: :controller do
  render_views

  let(:dom) { Capybara::Node::Simple.new(response.body) }
  let(:camp) { Fabricate(:pbs_camp, groups: [groups(:bund)]) }
  let(:group) { camp.groups.first }
  let(:bulei) { people(:bulei) }

  context "show restricted roles" do
    it "creates links for restricted role people" do
      advisor_mountain = Fabricate(Group::Bund::Coach.name.to_sym, group: groups(:bund)).person
      camp.update(advisor_mountain_security_id: advisor_mountain.id)

      sign_in(bulei)

      get :show, params: {group_id: group.id, id: camp.id}

      advisor_mountain_link = person_path(id: advisor_mountain)
      expect(dom.find_link(advisor_mountain.to_s)[:href]).to eq advisor_mountain_link
    end

    it "only displays person's name if no access to show site" do
      advisor_mountain = Fabricate(Group::Bund::Coach.name.to_sym, group: groups(:bund)).person
      camp.update(advisor_mountain_security_id: advisor_mountain.id)

      participation = Fabricate(:pbs_participation, event: camp)
      Fabricate(Event::Camp::Role::Helper.name.to_sym, participation: participation)
      participant = participation.person
      sign_in(participant)

      get :show, params: {group_id: group.id, id: camp.id}

      expect(dom).to have_no_selector("dl a", text: advisor_mountain.to_s)
      expect(dom).to have_selector("dl dd", text: advisor_mountain.to_s)
    end

    def find_node_for_field(dom, key)
      attr = Regexp.escape(Event::Camp.human_attribute_name(key))
      dom.find("dl dt",
        text: /^#{attr}$/)
        .find(:xpath, "following-sibling::*[1]")
    end

    def assert_advisor(advisor_key, text, warning)
      get :show, params: {group_id: group.id, id: camp.id}

      node = find_node_for_field(dom, "#{advisor_key}_id")
      expect(node.text).to eq(text)
      if warning
        expect(node).to have_selector(".label-warning")
      else
        expect(node).not_to have_selector(".label-warning")
      end
    end

    describe "coach/abteilungsleitung warnings" do
      before do
        camp.participations.destroy_all
        sign_in(bulei)
      end

      %w[abteilungsleitung coach].each do |key|
        context key do
          it "is marked as unassigned if not set" do
            assert_advisor(key, "Niemand zugeordnet\n", true)
          end

          it "is marked as assigned if set" do
            camp.update("#{key}_id" => bulei.id)

            text = bulei.to_s
            text += "\nNicht bestätigt\nBesucht das Lager nicht\n" if key == "coach"
            # rubocop:todo Layout/LineLength
            text += "\nNicht im Lager anwesend\nBesucht das Lager nicht\n" if key == "abteilungsleitung"
            # rubocop:enable Layout/LineLength
            assert_advisor(key, text, false)
          end
        end
      end
    end

    describe "advisor warnings" do
      before do
        camp.participations.destroy_all
        sign_in(bulei)
      end

      context "security flags not set" do
        context "no security leaders assigned" do
          %w[advisor_mountain_security advisor_snow_security advisor_water_security].each do |key|
            context key do
              it "is marked as unassigned if advisor not set" do
                camp.participations.destroy_all
                assert_advisor(key, "(niemand)", false)
              end

              it "is marked as assigned if advisor set" do
                camp.update("#{key}_id" => bulei.id)
                assert_advisor(key, bulei.to_s, false)
              end
            end
          end
        end

        context "security leaders assigned" do
          before do
            [Event::Camp::Role::LeaderMountainSecurity, Event::Camp::Role::LeaderSnowSecurity,
              Event::Camp::Role::LeaderWaterSecurity].each do |role|
              Fabricate(role.name.to_sym, participation: Fabricate(:pbs_participation, event: camp))
            end
          end

          %w[advisor_mountain_security advisor_snow_security advisor_water_security].each do |key|
            context key do
              it "is marked as unassigned if advisor not set" do
                camp.participations.destroy_all
                assert_advisor(key, "(niemand)", false)
              end

              it "is marked as assigned if advisor set" do
                camp.update("#{key}_id" => bulei.id)
                assert_advisor(key, bulei.to_s, false)
              end
            end
          end
        end
      end

      context "security flags set" do
        before do
          camp.update!(j_s_security_mountain: true,
            j_s_security_snow: true,
            j_s_security_water: true)
        end

        context "no security leaders assigned" do
          %w[advisor_mountain_security advisor_snow_security advisor_water_security].each do |key|
            context key do
              it "is marked as unassigned if advisor not set" do
                camp.participations.destroy_all
                assert_advisor(key, "Niemand zugeordnetKeine Leitenden erfasst", true)
              end

              it "is marked as assigned if advisor set but with leader warning" do
                camp.update("#{key}_id" => bulei.id)
                assert_advisor(key, "#{bulei}Keine Leitenden erfasst", true)
              end
            end
          end
        end

        context "security leaders assigned" do
          before do
            [Event::Camp::Role::LeaderMountainSecurity, Event::Camp::Role::LeaderSnowSecurity,
              Event::Camp::Role::LeaderWaterSecurity].each do |role|
              Fabricate(role.name.to_sym, participation: Fabricate(:pbs_participation, event: camp))
            end
          end

          %w[advisor_mountain_security advisor_snow_security advisor_water_security].each do |key|
            context key do
              it "is marked as unassigned if advisor not set" do
                camp.participations.destroy_all
                assert_advisor(key, "Niemand zugeordnetKeine Leitenden erfasst", true)
              end

              it "is marked as assigned if advisor set" do
                camp.update("#{key}_id" => bulei.id)
                assert_advisor(key, bulei.to_s, false)
              end
            end
          end
        end
      end
    end
  end

  context "show details" do
    let(:child) { people(:child) }
    let(:camp_leader) { people(:al_schekka) }
    let(:detail_attrs) do
      [:canton, :coordinates,
        :altitude, :emergency_phone,
        :advisor_mountain_security_id,
        :landlord, :landlord_permission_obtained,
        :j_s_kind, :local_scout_contact_present,
        :local_scout_contact, :location]
    end

    before do
      child_participation = Fabricate(:pbs_participation, event: camp, participant: child)
      Fabricate(Event::Camp::Role::Participant.name, participation: child_participation)
      leader_participation = Fabricate(:pbs_participation, event: camp, participant: camp_leader)
      Fabricate(Event::Camp::Role::Leader.name, participation: leader_participation)

      update_camp_attrs
    end

    it "does not show details to person with participant role" do
      sign_in(child)

      get :show, params: {group_id: group.id, id: camp.id}

      detail_attrs.each do |attr|
        assert_no_attr(attr)
      end

      expect(dom).not_to have_selector("h2", text: "Erwartete Anzahl Teilnehmende")
      expect(dom).not_to have_selector("dt", text: "Durchgeführt von")
    end

    it "shows details to person with event leader role" do
      sign_in(camp_leader)

      get :show, params: {group_id: group.id, id: camp.id}

      detail_attrs.each do |attr|
        assert_attr(attr)
      end

      expect(dom).to have_selector("h2", text: "Erwartete Anzahl Teilnehmende")
      expect(dom).to have_selector("dt", text: "Durchgeführt von")
    end

    it "shows details to person with update permission" do
      sign_in(bulei)

      get :show, params: {group_id: group.id, id: camp.id}

      detail_attrs.each do |attr|
        assert_attr(attr)
      end

      expect(dom).to have_selector("h2", text: "Erwartete Anzahl Teilnehmende")
      expect(dom).to have_selector("dt", text: "Durchgeführt von")
    end

    def assert_attr(attr)
      label = camp_attr_label(attr)
      expect(dom).to have_selector("dt", text: label)
    end

    def assert_no_attr(attr)
      label = camp_attr_label(attr)
      expect(dom).not_to have_selector("dt", text: label)
    end

    def camp_attr_label(attr)
      event_attr_label = I18n.t("activerecord.attributes.event." + attr.to_s)
      I18n.t("activerecord.attributes.event/camp." + attr.to_s, default: event_attr_label)
    end

    def update_camp_attrs
      camp.update(expected_participants_wolf_f: 33,
        canton: "zz",
        coordinates: "34",
        altitude: "344",
        emergency_phone: "344",
        advisor_mountain_security_id: people(:bulei).id,
        landlord: "foo",
        local_scout_contact_present: true,
        local_scout_contact: "foo guy",
        location: "foo place")
      camp.update_column(:j_s_kind, "j_s_child")
    end
  end

  context "crisis_team_members" do
    let(:camp_leader) { people(:al_schekka) }
    let(:camp) { Fabricate(:pbs_camp, groups: [groups(:bern)]) }
    let(:outside_camp) { Fabricate(:pbs_camp, groups: [groups(:zuerich)]) }
    let(:canton) { groups(:be) }

    before do
      sign_in(people(:be_crisis_member))
    end

    context "for camps from own canton" do
      before do
        leader_participation = Fabricate(:pbs_participation, event: camp, participant: camp_leader)
        Fabricate(Event::Camp::Role::Leader.name, participation: leader_participation)
      end

      it "show contact details of camp leader" do
        get :show, params: {group_id: group.id, id: camp.id}
        expect(dom).to have_selector("a", text: camp_leader.email)
      end

      it "shows nothing if no leader is assigned" do
        camp.participations.destroy_all
        get :show, params: {group_id: group.id, id: camp.id}
        expect(dom).not_to have_selector("a", text: camp_leader.email)
      end
    end

    context "for camp of other cantons" do
      before do
        leader_participation = Fabricate(:pbs_participation, event: outside_camp,
          participant: camp_leader)
        Fabricate(Event::Camp::Role::Leader.name, participation: leader_participation)
      end

      it "does not allow access" do
        expect do
          get :show, params: {group_id: outside_camp.group_ids.first, id: outside_camp.id}
        end.to raise_error(CanCan::AccessDenied)
      end

      it "show contact details if camp is located in own canton" do
        outside_camp.update!(canton: "be")
        canton.update!(cantons: ["be"])

        get :show, params: {group_id: outside_camp.group_ids.first, id: outside_camp.id}
        expect(dom).to have_selector("a", text: camp_leader.email)
      end
    end
  end

  context "j_s_kind form field" do
    before { sign_in(bulei) }

    let(:j_s_kind_radios) { dom.all("input[type=radio][name='event[j_s_kind]']") }

    def get_new_camp
      get :new, params: {group_id: groups(:bund).id, event: {type: "Event::Camp"}}
    end

    context "before introduction of J+S-Lager" do
      around { |example| travel_to(Event::Campy::J_S_CAMP_SINCE - 1.day) { example.run } }

      it "lists former j_s_kinds with empty value preselected" do
        get_new_camp

        expect(j_s_kind_radios.map(&:value)).to eq ["", "j_s_child", "j_s_youth", "j_s_mixed"]
        expect(j_s_kind_radios.find(&:checked?).value).to eq ""
        expect(dom).to have_selector("label", text: "Kein J+S-Lager")
      end
    end

    context "after introduction of J+S-Lager" do
      around { |example| travel_to(Event::Campy::J_S_CAMP_SINCE + 1.day) { example.run } }

      it "lists j_s_camp first and preselected" do
        get_new_camp

        expect(j_s_kind_radios.map(&:value)).to eq ["j_s_camp", ""]
        expect(j_s_kind_radios.find(&:checked?).value).to eq "j_s_camp"
        expect(dom).to have_selector("label", text: "J+S-Lager")
        expect(dom).to have_selector("label", text: "Kein J+S-Lager")
      end

      it "shows j_s_kind of past camp as text only" do
        camp.update_column(:j_s_kind, "j_s_youth")

        get :edit, params: {group_id: group.id, id: camp.id}

        expect(j_s_kind_radios).to be_empty
        expect(dom).to have_text "J+S Jugendsport"
      end

      it "shows radios for camp ending after introduction of J+S-Lager" do
        camp.dates.first.update_column(:start_at, 1.week.from_now)

        get :edit, params: {group_id: group.id, id: camp.id}

        expect(j_s_kind_radios.map(&:value)).to eq ["j_s_camp", ""]
      end
    end
  end

  context "camp leader checkpoint attrs" do
    before { sign_in(bulei) }

    it "checkpoint checkboxes are disabled for non camp leader user" do
      get :edit, params: {group_id: group.id, id: camp.id}

      expect(dom).to have_selector("input#event_lagerreglement_applied[disabled=disabled]")
      expect(dom).to have_selector("input#event_j_s_rules_applied[disabled=disabled]")
      expect(dom).to have_selector("input#event_kantonalverband_rules_applied[disabled=disabled]")
    end

    it "checkpoint checkboxes to camp leader user" do
      camp.update!(leader_id: people(:bulei).id)

      get :edit, params: {group_id: group.id, id: camp.id}

      expect(dom).not_to have_selector("input#event_lagerreglement_applied[disabled=disabled]")
      expect(dom).to have_selector("input#event_lagerreglement_applied")
      expect(dom).not_to have_selector("input#event_j_s_rules_applied[disabled=disabled]")
      expect(dom).to have_selector("input#event_j_s_rules_applied")
      # rubocop:todo Layout/LineLength
      expect(dom).not_to have_selector("input#event_kantonalverband_rules_applied[disabled=disabled]")
      # rubocop:enable Layout/LineLength
      expect(dom).to have_selector("input#event_kantonalverband_rules_applied")
    end

    it "shows checkpoint values" do
      get :show, params: {group_id: group.id, id: camp.id}

      expect(dom).to have_selector("span", text: "Lagerreglement berücksichtigt/eingehalten: nein")
      expect(dom).to have_selector("span",
        text: "Vorschriften Kantonalverband berücksichtigt/eingehalten: nein")
      expect(dom).to have_selector("span",
        text: "J+S-Lager Vorschriften berücksichtigt/eingehalten: nein")
    end
  end

  context "submit camp button" do
    before { sign_in(bulei) }

    it "not shown if not coach user" do
      get :show, params: {group_id: group.id, id: camp.id}

      expect(dom).not_to have_selector("a", text: "Einreichen")
      expect(dom).not_to have_selector("a.disabled", text: "Eigereicht")
    end

    it "is shown to coach user if camp not submitted" do
      camp.update!(coach_id: people(:bulei).id)

      get :show, params: {group_id: group.id, id: camp.id}

      expect(dom).to have_selector("a", text: "Einreichen")
    end

    it "is disabled if coach user and camp submitted" do
      camp.update!(coach_id: people(:bulei).id)
      submit_camp(camp)

      get :show, params: {group_id: group.id, id: camp.id}

      expect(dom).to have_selector("a.disabled", text: "Eingereicht")
    end

    def submit_camp(camp)
      camp.update!(leader_id: Fabricate(:person).id)
      camp.update!(required_camp_attributes_for_submit)
      expect(camp.reload).to be_valid
    end

    def required_camp_attributes_for_submit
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
       expected_participants_pio_f: 3,
       camp_submitted_at: Time.zone.now.to_date - 1.day}
    end
  end
end
