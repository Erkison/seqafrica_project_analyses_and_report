report_dir=$1
x=$(basename $report_dir)
project_name=${x%_report_dir}

mkdir -p ${report_dir}/QC

# Set headers for output files
echo "Sample,Genus,NumContamSNVs,ContamStatus,PercentContam,PercentContamStandardDeviation,BasesExamined,DatabaseDownloadDate" > ${report_dir}/QC/${project_name}_failures.confindr.csv
echo -e "$(head -n 1 /data/ghru/local_sequencing/220202_M07254_0008/assembly_output/quality_reports/qualifyr_report.tsv)" > ${report_dir}/QC/${project_name}_failures.qualifyr.tsv

xIFS=$IFS
IFS=$'\n'
for each in $(cat ${report_dir}/${project_name}_analysis_data.tsv); do
  if [[ "$each" != "id"* ]]; then
    qc_res=$(echo $each | cut -f10)
    id=$(echo $each | cut -f1)
    run=$(echo $each | cut -f2);
    if [[ "$qc_res" == "FAILURE" ]]; then
      if [[ -f /data/ghru/local_sequencing/${run}/assembly_output/confindr/${id}_confindr_report.csv ]]; then
        echo $(tail -n1 /data/ghru/local_sequencing/${run}/assembly_output/confindr/${id}_confindr_report.csv) >> ${report_dir}/QC/${project_name}_failures.confindr.csv
      fi
      echo -e $(grep ${id} /data/ghru/local_sequencing/${run}/assembly_output/quality_reports/qualifyr_report.tsv) >> ${report_dir}/QC/${project_name}_failures.qualifyr.tsv
    fi;
  fi;
done
IFS=$xIFS
