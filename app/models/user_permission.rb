# frozen_string_literal: true

# == Schema Information
#
# Table name: user_permissions
#
#  id                 :integer          not null, primary key
#  user_id            :integer
#  user_role          :integer          default("user"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  permission_sets    :string           default([]), not null, is an Array
#  access_country_ids :integer          default([]), not null, is an Array
#

class UserPermission < ApplicationRecord
  PERMISSION_SETS = %w[observations_qa private_sector content].freeze

  enum :user_role, {user: 0, operator: 1, ngo: 2, ngo_manager: 4,
                    staff: 5, admin: 3, government: 6, holding: 7}.freeze

  self.ignored_columns += ["permissions"]

  belongs_to :user

  before_validation :normalize_permission_sets, :normalize_access_country_ids

  validate :permission_sets_must_be_known
  validate :access_country_ids_must_exist

  def self.human_permission_set(set)
    I18n.t("activerecord.enums.user_permission.permission_sets.#{set}")
  end

  def permissions
    JSON.parse(role_permissions.to_json)
  end

  def role_permissions
    case user_role
    when "operator"
      {user: {manage: {id: user.id}},
       operator_document: {manage: {operator_id: user.operator_id}},
       operator_document_annex: {manage: {operator_document: {operator_id: user.operator_id}}},
       observation: {read: {}},
       fmu: {ru: {}},
       operator: {ru: {id: user.operator_id}},
       sawmill: {create: {}, ud: {operator_id: user.operator_id}}}
    when "holding"
      {user: {manage: {id: user.id}},
       operator_document: {manage: {operator: {holding_id: user.holding_id}}},
       operator_document_annex: {manage: {operator_document: {operator: {holding_id: user.holding_id}}}},
       observation: {read: {}},
       fmu: {ru: {}},
       operator: {ru: {holding_id: user.holding_id}},
       sawmill: {create: {}, ud: {operator: {holding_id: user.holding_id}}}}
    when "ngo"
      {user: {manage: {id: user.id}},
       observation: {manage: {observers: {id: user.all_managed_observer_ids}}, create: {}},
       observation_report: {update: {observers: {id: user.all_managed_observer_ids}}, create: {}},
       observation_documents: {ud: {observations: {is_active: false, observers: {id: user.all_managed_observer_ids}}}, create: {}},
       category: {read: {}},
       subcategory: {read: {}},
       government: {cru: {}},
       species: {read: {}},
       operator: {cru: {}},
       law: {read: {}},
       severity: {read: {}},
       observer: {read: {}, update: {id: user.all_managed_observer_ids}},
       fmu: {read: {}},
       operator_document: {read: {}},
       required_operator_document_group: {read: {}},
       required_operator_document: {read: {}}}
    when "ngo_manager"
      {
        user: {manage: {id: user.id}},
        observation: {manage: {observers: {id: user.all_managed_observer_ids}}, update: {observers: {id: user.reviewable_observer_ids}}, read: {}, create: {}},
        observation_report: {update: {observers: {id: user.all_managed_observer_ids}}, create: {}},
        observation_documents: {ud: {observations: {is_active: false, observers: {id: user.all_managed_observer_ids}}}, create: {}},
        category: {cru: {}},
        subcategory: {cru: {}},
        government: {cru: {}},
        species: {cru: {}},
        operator: {cru: {}},
        law: {cru: {}},
        severity: {cru: {}},
        observer: {read: {}, update: {id: user.all_managed_observer_ids}},
        fmu: {read: {}, update: {}},
        operator_document: {manage: {}},
        required_operator_document_group: {cru: {}},
        required_operator_document: {cru: {}},
        file_data_import: {manage: {}},
        quality_controls: {cru: {reviewable_id: user.quality_controlable_observations.pluck(:id), reviewable_type: "Observation"}}
      }
    when "government"
      {
        user: {manage: {id: user.id}},
        gov_document: {rud: {country_id: user.country_id}, create: {}}
      }
    else
      {user: {current: {id: user.id}, read: {id: user.id}}, observations: {read: {}}}
    end
  end

  private

  def normalize_permission_sets
    self.permission_sets = staff? ? Array(permission_sets).compact_blank.uniq : []
  end

  def permission_sets_must_be_known
    unknown = permission_sets - PERMISSION_SETS
    errors.add(:permission_sets, :inclusion) if unknown.any?
  end

  # staff only see country-scoped data (private sector, observations) of these countries
  def normalize_access_country_ids
    self.access_country_ids = staff? ? Array(access_country_ids).compact_blank.map(&:to_i).uniq : []
  end

  def access_country_ids_must_exist
    errors.add(:access_country_ids, :inclusion) if Country.where(id: access_country_ids).count != access_country_ids.size
  end
end
