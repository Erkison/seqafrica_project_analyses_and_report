proj_dir=/data/seqafrica/projects/

for each in $(ls -d ${proj_dir}/??_???_????);
do
    if [[ -d ${each}/species_fastas ]]  && [[ -d ${each}/species_fastqs ]]; then
	echo "Already linked sequence files for $(basename $each). Skipping..."
    else
	echo "Linking sequence files for $(basename $each)..."
	link_local_sequence_files_for_single_projects.sh ${each}/*_ids.txt $each;
    fi
done
