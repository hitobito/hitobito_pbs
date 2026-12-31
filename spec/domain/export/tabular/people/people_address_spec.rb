#  Copyright (c) 2012-2026, Pfadibewegung Schweiz. This file is part of
#  hitobito_pbs and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pbs.

require "spec_helper"
require "csv"

describe Export::Tabular::People::PeopleAddress do
  let(:person) { people(:bulei) }
  let(:list) { Person.where(id: person) }
  let(:data) {
    Export::Tabular::People::PeopleAddress.csv(list).delete_prefix(Export::Csv::UTF8_BOM)
  }
  let(:csv) { CSV.parse(data, headers: true, col_sep: Settings.csv.separator) }

  subject { csv }

  context "export" do
    context "first row" do
      subject { csv[0] }

      its(["Vorname"]) { is_expected.to eq person.first_name }
      its(["Nachname"]) { is_expected.to eq person.last_name }
      its(["Haupt-E-Mail"]) { is_expected.to eq person.email }
      its(["Ort"]) { is_expected.to eq person.town }
      its(["Rollen"]) { is_expected.to eq "Mitarbeiter*in GS Pfadibewegung Schweiz" }
      its(["Titel"]) { is_expected.to eq "Dr." }
      its(["Anrede"]) { is_expected.to eq "Sehr geehrter Herr Dr. Leiter" }
      its(["Kantonalverband"]) { is_expected.to eq "CH" }
    end

    it "renders salutation in person language" do
      person.update!(language: "fr")

      expect(csv[0]["Anrede"]).to eq "Cher Monsieur Dr. Leiter"
    end
  end

  context "export_full" do
    let(:data) { Export::Tabular::People::PeopleFull.csv(list) }

    its(:headers) { is_expected.to include("Titel") }

    context "first row" do
      subject { csv[0] }

      its(["Titel"]) { is_expected.to eq "Dr." }
      its(["Anrede"]) { is_expected.to eq "Sehr geehrter Herr Dr. Leiter" }
      its(["PBS Personennummer"]) { is_expected.to be_present.and eq(person.pbs_number) }
    end
  end
end
