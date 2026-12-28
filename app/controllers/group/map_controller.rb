# frozen_string_literal: true

#  Copyright (c) 2025, German Contingent for the Worldscoutjamboree 2027. This file is part of
#  hitobito_wsjrdp_2027 and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_wsjrdp_2027.

class Group::MapController < ApplicationController
  include ContractHelper

  before_action :authorize_action
  before_action :redirect_to_layer
  prepend_before_action :group

  decorates :group

  def index
    allowed_statuses = ["confirmed", "in_review", "reviewed"]
    groups = @group.self_and_descendants

    role_sql = <<~SQL.squish
      CASE
        WHEN payment_role LIKE '%::Unit::Member' THEN 'Youth Participant'
        WHEN payment_role LIKE '%::Unit::Leader' THEN 'Unit Leader'
        WHEN payment_role LIKE '%::Root::Member' OR payment_role LIKE '%::Root::Leader' THEN 'CMT'
        WHEN payment_role LIKE '%::Ist::Member' THEN 'IST'
        ELSE NULL
      END
    SQL

    selected_cols = [
      :first_name, :last_name, :longitude, :latitude,
      :id, :primary_group_id, :rdp_association, :rdp_association_region,
      :rdp_association_sub_region, :rdp_association_group, :payment_role
    ]
    @people = ::Person.joins(:groups).joins(:roles)
      .where(groups: {id: groups.pluck(:id)})
      .where(status: allowed_statuses)
      .where.not(longitude: nil, latitude: nil)
      .distinct
      .select(
        *selected_cols,
        "#{role_sql} AS role",
        "COALESCE(unit_code, cluster_code) AS unit_code"
      )

    association_combinations = @people.reorder(nil)
      .where.not(rdp_association: nil)
      .where.not(rdp_association_region: nil)
      .distinct
      .pluck(:rdp_association, :rdp_association_region)
      .sort

    @associations_and_regions = association_combinations.group_by(&:first)
      .transform_values { |v| v.map(&:last) }

    @people.each do |p|
      p.unit_code = normalized_unit_code(p.unit_code)
    end

    @unit_codes = Set.new(@people.to_a.map { |p| p.unit_code }.select { |uc| uc }).to_a.sort
    @people_json = @people.map { |p|
      p.as_json(only: [*selected_cols, "role", "unit_code"]).merge("unit_color" => unit_color(p.unit_code))
    }.to_json

    render :index
  end

  private

  def authorize_action
    authorize!(:show_statistics, group)
  end

  def redirect_to_layer
    unless group.layer?
      redirect_to group_statistics_path(group.layer_group_id)
    end
  end

  def group
    @group ||= Group.find(params[:group_id])
  end
end
