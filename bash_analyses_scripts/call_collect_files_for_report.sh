#!/bin/bash


projects_dir=/data/seqafrica/projects/


for proj in $(ls -d ${projects_dir}/??_???_????);
do
    project_name=$(basename $proj)
    if [ -d $proj/${project_name}_report_dir ]; then
	echo -e "\nALready collected reports for $proj"
    else
	echo -e "\nCollecting reports for $proj"
	bash /data/seqafrica/scripts/collect_files_for_report.sh $proj
    fi
done
