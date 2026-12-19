# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# A run as the API answers it: what a caller needs to show a preview, ask
# for approval and apply exactly that.
class Wsjrdp::Sync::RunSummary
  def self.call(run) = new(run).to_h

  def initialize(run)
    @run = run
  end

  def to_h
    {
      "id" => @run.id,
      "source" => @run.source,
      "status" => @run.status,
      "lifecycle" => @run.lifecycle,
      "error" => @run.error_message,
      "can_be_applied" => @run.can_be_applied?,
      "can_be_deleted" => @run.can_be_deleted?,
      "warnings_to_confirm" => @run.warnings?,
      "plan_digest" => @run.plan_digest,
      "stats" => @run.stats,
      "discarded_files" => Array(@run.additional_info["discarded_files"]),
      "parts" => @run.parts.sort_by(&:position).map { |part| part_hash(part) }
    }
  end

  private

  def part_hash(part)
    {
      "key" => part.part_key,
      "status" => part.status,
      "counts" => part.counts,
      "error" => part.error_message,
      "notices" => part.plan_object.warnings.map do |notice|
        {"level" => notice.level, "code" => notice.code, "message" => notice.message, "count" => notice.items.size}
      end
    }
  end
end
