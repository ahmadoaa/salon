#! /bin/bash

PSQL="psql --username=postgres --dbname=salon -qAt --no-align -c"

MAIN_MENU(){
  $PSQL "select service_id, name from services;" | while IFS='|' read -r S_ID S_NM;
  do
    echo "$S_ID) $S_NM"
  done

  read SERVICE_ID_SELECTED

  RESERVE $SERVICE_ID_SELECTED
}

RESERVE(){
  SERVICE_NAME=$($PSQL "select name from services where service_id='$1';")
  if [[ -z $SERVICE_NAME ]] 
  then
    # not found
    echo -e "\nI could not find that service. What would you like today?"
    MAIN_MENU
  else  
    echo -e "\nWhat's your phone number?"
    read CUSTOMER_PHONE

    IFS='|' read -r CUSTOMER_ID CUSTOMER_NAME < <(
      $PSQL "select customer_id, name from customers where phone='$CUSTOMER_PHONE' limit 1;"
    )

    if [[ -z $CUSTOMER_ID ]]
    then
      # create customer
      echo -e "\nI don't have a record for that phone number, what's your name?"
      read CUSTOMER_NAME

      CUSTOMER_ID=$($PSQL "insert into customers(name, phone) values('$CUSTOMER_NAME','$CUSTOMER_PHONE') returning customer_id;")
      if [[ -z $CUSTOMER_ID ]]
      then
        # fatal error
        echo -e "\nUnable to create customer, please visit us later!"
        return;
      fi
    fi

    # get time
    echo -e "\nWhat time would you like your $SERVICE_NAME, $CUSTOMER_NAME?"
    read SERVICE_TIME

    # reserve
    APP_ID=$($PSQL "insert into appointments(customer_id, service_id, time) values($CUSTOMER_ID, $1, '$SERVICE_TIME') returning appointment_id;")
    if [[ -z $APP_ID ]]
    then
      # fatal error
      echo -e "\nUnable to create appointment, please visit us later!"
      return;
    else
      echo -e "\nI have put you down for a $SERVICE_NAME at $SERVICE_TIME, $CUSTOMER_NAME."
    fi
  fi
}

echo -e "\n~~~~~ MENVUE SALON ~~~~~\n"

echo -e "Welcome to MenVue Salon, how can I help you?\n"

MAIN_MENU
