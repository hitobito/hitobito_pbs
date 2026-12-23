# frozen_string_literal: true

#  Copyright (c) 2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs

require "spec_helper"

describe "Edit event", js: true do
  let(:person) { people(:bulei) }
  let(:group) { groups(:schekka) }
  let(:camp) { events(:schekka_camp) }
  let(:supercamp) { events(:schekka_supercamp) }

  before { sign_in(person) }

  it "removes the supercamp from the camp" do
    camp.move_to_child_of(supercamp)
    visit edit_group_event_path(group, camp)
    expect(page).to have_text("Übergeordnetes Lager")

    click_link "Entfernen"
    expect(page).to have_no_text("Übergeordnetes Lager")

    click_button "Speichern", match: :first
    expect(page).to have_text("Lager Sommerlager wurde erfolgreich aktualisiert.")
    expect(camp.reload.parent_id).to be_nil
  end

  it "shows local scout contact fields for camps abroad" do
    camp.update_columns(canton: Event::Camp::ABROAD_CANTON)
    visit edit_group_event_path(group, camp)

    expect(page).to have_field("event_local_scout_contact_present")
  end

  it "hides local scout contact fields for camps in switzerland" do
    camp.update_columns(canton: "be")
    visit edit_group_event_path(group, camp)

    expect(page).to have_field("event_canton", visible: :all)
    expect(page).to have_no_field("event_local_scout_contact_present")
  end
end
