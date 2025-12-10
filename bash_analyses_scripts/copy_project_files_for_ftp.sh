#!/bin/bash

#USAGE
# collect_project_files_for_ftp.sh <project_dir>

project_dir=$1
project_name=$(basename $project_dir)
report_dir=${project_dir}/${project_name}_report_dir

sanger_dest_dir=/home/biouser/seqafrica/ftp/$project_name

echo -e "\nCollecing report and sequence files for $project_dir. Please wait..."

mkdir -p ${project_dir}/files_for_ftp/fastas ${project_dir}/files_for_ftp/fastqs

# Copy the report and sequence files
cp -r ${report_dir}/amr_reports ${report_dir}/phylogeny  ${project_dir}/files_for_ftp
for species in $(ls ${project_dir}/species_fastas/); do
  if [[ $species == "unknown" ]] || [[ $species == "salmonella_enterica_subsp"* ]]; then
    echo "Skipping $species"
  else
    # echo $species
    bash /usr/local/bin/copy_original_files.sh ${project_dir}/species_fastas/${species} ${project_dir}/files_for_ftp/fastas
    bash /usr/local/bin/copy_original_files.sh ${project_dir}/species_fastqs/${species} ${project_dir}/files_for_ftp/fastqs
  fi
done

# Copy to the sanger server
rsync -Pa ${project_dir}/files_for_ftp biouser@137.205.69.162:${sanger_dest_dir}

# Now log in to the sanger server and copy these files to the user's ftp home
