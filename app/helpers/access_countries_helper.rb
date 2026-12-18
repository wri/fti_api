# frozen_string_literal: true

# Option lists in backoffice filters and forms: staff only get records of their access countries.
module AccessCountriesHelper
  def limit_to_access_countries(relation)
    return relation unless current_user&.staff?

    country_ids = current_user.user_permission.access_country_ids
    model = relation.klass
    if model <= Country
      relation.where(id: country_ids)
    elsif model.column_names.include?("country_id")
      relation.where(country_id: country_ids)
    elsif model <= Observer
      relation.where(id: Observer.joins(:countries).where(countries: {id: country_ids}).select(:id))
    else
      active_admin_authorization.scope_collection(relation)
    end
  end

  # keeps the record's current values, so saving a form never drops them
  def access_country_options(relation, current = [])
    limit_to_access_countries(relation).to_a | Array(current).compact
  end
end
