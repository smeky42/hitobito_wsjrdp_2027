# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# One run of the Synchronisation (doc/fin/sync.md): the parts chosen, who
# started and confirmed it, and how far it got.
class WsjrdpSyncRun < ActiveRecord::Base
  # Fetching and planning; files may still be written.
  STARTING = "starting"
  PLANNED = "planned"
  APPLYING = "applying"
  STOPPED = "stopped"
  APPLIED = "applied"
  PARTLY_APPLIED = "partly_applied"
  # Nothing to change: ended right after the preview.
  UNCHANGED = "unchanged"
  FAILED = "failed"
  CANCELLED = "cancelled"
  # Its files are being deleted; the run itself goes next.
  DELETING = "deleting"
  STATES = [STARTING, PLANNED, APPLYING, STOPPED, APPLIED, PARTLY_APPLIED, UNCHANGED, FAILED, CANCELLED,
    DELETING].freeze
  # A run in these states may still write, unless it is a dry run.
  OPEN = [PLANNED, STOPPED].freeze
  # A request works on a run in these states until its progress deadline.
  BUSY = [STARTING, APPLYING].freeze

  # Every run starts temporary. A dry run never writes; the first write to
  # the database makes a run permanent. Only permanent runs are kept for good.
  TEMPORARY = "temporary"
  DRY_RUN = "dry_run"
  PERMANENT = "permanent"
  LIFECYCLES = [TEMPORARY, DRY_RUN, PERMANENT].freeze

  belongs_to :credential, class_name: "WsjrdpCredential", optional: true
  belongs_to :started_by, class_name: "Person", optional: true
  belongs_to :confirmed_by, class_name: "Person", optional: true
  belongs_to :warnings_confirmed_by, class_name: "Person", optional: true
  has_many :parts, -> { order(:position) }, class_name: "WsjrdpSyncRunPart", foreign_key: :run_id,
    inverse_of: :run, dependent: :destroy
  # The files it was started with, deleted together with the run.
  has_many :documents, -> { order(:id) }, as: :subject, class_name: "WsjrdpDocument", inverse_of: :subject # rubocop:disable Rails/HasManyOrHasOneDependent

  validates :source, :started_at, presence: true
  validates :status, inclusion: {in: STATES}
  validates :lifecycle, inclusion: {in: LIFECYCLES}

  scope :newest_first, -> { order(started_at: :desc, id: :desc) }
  scope :deletable, -> { where.not(lifecycle: PERMANENT) }

  def open? = OPEN.include?(status)

  def can_be_applied? = open? && !dry_run?

  def dry_run? = lifecycle == DRY_RUN

  def permanent? = lifecycle == PERMANENT

  def cancelled? = status == CANCELLED

  # A request still works on it.
  def busy?(now = Time.current) = BUSY.include?(status) && !overdue?(now)

  # Stuck: busy, but its progress deadline has passed.
  def stuck?(now = Time.current) = BUSY.include?(status) && overdue?(now)

  def can_be_cancelled?(now = Time.current) = can_be_applied? || stuck?(now)

  def can_be_deleted?(now = Time.current) = !permanent? && !busy?(now)

  # Marks the run and its documents permanent; call it in the transaction of
  # every write, so a rollback takes the mark back too. Raises Superseded
  # unless the run still has the status of the request that writes.
  def make_permanent!(while_status:)
    raise Wsjrdp::Sync::Superseded unless self.class.lock.where(id: id).pick(:status) == while_status

    self.class.where(id: id).where.not(lifecycle: PERMANENT).update_all(lifecycle: PERMANENT)
    Wsjrdp::Sync::Uploads.make_permanent!(id)
    self[:lifecycle] = PERMANENT
    clear_attribute_change(:lifecycle)
  end

  def modified_rows = Wsjrdp::Sync::Stats.of(stats)

  # The time of its phases, in ms.
  def duration_ms = timings.sum { |entry| entry["duration_ms"].to_i }

  # Whether a plan still to write holds a warning (not just a hint).
  def warnings? = parts.any? { |part| part.writable? && part.warnings? }

  # One digest over the plans of all parts, for a caller that applies what it
  # was shown.
  def plan_digest
    Digest::SHA256.hexdigest(parts.sort_by(&:position).map { |part| [part.part_key, part.plan_digest] }.to_json)
  end

  private

  def overdue?(now) = progress_deadline_at.nil? || progress_deadline_at <= now
end
