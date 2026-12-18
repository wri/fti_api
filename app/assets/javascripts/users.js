$(document).ready(function() {
  updateFields();
  $('#user_user_permission_attributes_user_role').on('change', updateFields);
  $('#user_user_permission_attributes_permission_sets_input input[type=checkbox]').on('change', updateFields);
})

function updateFields() {
  const userRole = $('#user_user_permission_attributes_user_role').val();
  const permissionSets = $('#user_user_permission_attributes_permission_sets_input input[type=checkbox]:checked')
    .map(function() { return this.value; }).get();
  const observerInput = $('#user_observer_id');
  const managedObserversInput = $('#user_managed_observer_ids');
  const documentNotificationCountriesInput = $('#user_document_notification_country_ids');
  const notificationsSection = $('#user-notifications');
  const operatorInput = $('#user_operator_id');
  const holdingInput = $('#user_holding_id');
  const qc1ObserversInput = $('#user_qc1_observer_ids');
  const qc2ObserversInput = $('#user_qc2_observer_ids');
  const permissionSetsInput = $('#user_user_permission_attributes_permission_sets_input');
  const accessCountriesInput = $('#user_user_permission_attributes_access_country_ids_input');

  const showInput = (input) => {
    input.prop('disabled', false);
    input.parent().show();
  };
  const hideInput = (input) => {
    input.prop('disabled', true);
    input.parent().hide();
  };
  const showNotifications = () => {
    showInput(documentNotificationCountriesInput);
    notificationsSection.show();
  };

  hideInput(operatorInput);
  hideInput(holdingInput);
  hideInput(observerInput);
  hideInput(managedObserversInput);
  hideInput(documentNotificationCountriesInput);
  hideInput(qc1ObserversInput);
  hideInput(qc2ObserversInput);
  permissionSetsInput.hide();
  accessCountriesInput.hide();
  notificationsSection.hide();

  switch (userRole) {
    case 'holding':
      showInput(holdingInput);
      break;
    case 'ngo_manager':
      showInput(qc1ObserversInput);
      showInput(qc2ObserversInput);
    case 'ngo':
      showInput(observerInput);
      showInput(managedObserversInput);
      break;
    case 'operator':
      showInput(operatorInput);
      break;
    case 'admin':
      showInput(managedObserversInput);
      showInput(qc1ObserversInput);
      showInput(qc2ObserversInput);
      showNotifications();
      break;
    case 'staff': {
      const observationsQa = permissionSets.includes('observations_qa');
      const privateSector = permissionSets.includes('private_sector');
      permissionSetsInput.show();
      if (observationsQa || privateSector) accessCountriesInput.show();
      if (observationsQa) {
        showInput(qc1ObserversInput);
        showInput(qc2ObserversInput);
      }
      if (privateSector) showNotifications();
      break;
    }
  }
}
