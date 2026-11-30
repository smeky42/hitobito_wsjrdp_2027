# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

describe MossSupplierCompletionJob do
  let(:person) { people(:yp_a_1) }
  let(:records) { Pathname(Dir.mktmpdir) }
  let(:record) do
    Wsjrdp2027::MossWriteRecord.start(person, action: Wsjrdp2027::MossSupplierCreation::ACTION,
      data: {"actor_id" => people(:admin).id}).tap { |record| record.update("outcome" => "created_without_number") }
  end

  before { allow(Wsjrdp2027::MossWriteRecord).to receive(:root).and_return(records) }

  after { FileUtils.remove_entry(records) }

  def completion_outcome(outcome)
    completion = instance_double(Wsjrdp2027::MossSupplierCompletion,
      call: Wsjrdp2027::MossSupplierCompletion::Result.new(outcome: outcome, account: nil, message: ""))
    allow(Wsjrdp2027::MossSupplierCompletion).to receive(:new).and_return(completion)
  end

  it "runs again after a growing pause while Moss gives no number, and notes the next run" do
    completion_outcome("waiting")

    expect { described_class.new(record.name, 2).perform }.to change(Delayed::Job, :count).by(1)
    expect(Delayed::Job.last.run_at).to be_within(5.seconds).of(4.minutes.from_now)
    expect(record.content["background"]).to include("run" => 4)
  end

  it "goes on when the person who started it is gone" do
    record.update("actor_id" => -1)
    completion_outcome("waiting")

    expect { described_class.new(record.name, 0).perform }.to change(Delayed::Job, :count).by(1)
    expect(Wsjrdp2027::MossSupplierCompletion).to have_received(:new).with(an_instance_of(Wsjrdp2027::MossWriteRecord), actor: nil, by: "job")
  end

  it "stops once the creditor is stored, and gives up after the last pause" do
    completion_outcome("created")

    expect { described_class.new(record.name, 0).perform }.not_to change(Delayed::Job, :count)
    expect { described_class.new(record.name, described_class::PAUSES.size).schedule }
      .not_to change(Delayed::Job, :count)
    expect(record.content["background"]).to have_key("given_up_at")
  end
end
