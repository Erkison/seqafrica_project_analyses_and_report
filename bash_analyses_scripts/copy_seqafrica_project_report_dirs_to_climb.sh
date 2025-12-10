#!/bin/bash

projects_dir=/data/seqafrica/projects/

for proj in $(ls -d ${projects_dir}/??_???_????);
do
    project_name=$(basename $proj)
    # if project has a report dir generated
    if [ -d $proj/${project_name}_report_dir ]; then
	# if project name not in sent log, meaning project report has not been sent to climb
        if ! grep -wq "$project_name" ${projects_dir}/.reports_sent_to_climb.log; then
            echo -e "\nCopying report for $project_name\n"
	    rsync -Pa $proj/${project_name}_report_dir biouser@137.205.69.162:~/seqafrica/projects/
	    echo $project_name >> ${projects_dir}/.reports_sent_to_climb.log
        else
            echo -e "\nALready collected and sent reports for $project_name to climb server"
        fi
    else
        echo -e "\nNo reports generated yet for $proj"
    fi
done
