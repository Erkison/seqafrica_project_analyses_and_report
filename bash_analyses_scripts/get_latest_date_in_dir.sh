dir_with_dates=$1
dates=$(ls -d ${dir_with_dates}/????-??-??)

arr=($dates) # multiple dates each with format e.g. 2022-05-20

first=TRUE
if [[ ${#arr[@]} -gt 1 ]]; then
  for each in ${arr[@]}; do
    each_date=$(basename $each)
    each_date=$(date -d $each_date +%s)
    if [[ $first == "TRUE" ]]; then
      my_date=$each_date
    elif [[ $each_date -gt $my_date ]]; then
      my_date=$each_date
    else
      my_date=$my_date
    fi
    first=FALSE
  done
  echo $(date -d @${my_date} +%F)
else
  echo $(basename $dates)
fi

