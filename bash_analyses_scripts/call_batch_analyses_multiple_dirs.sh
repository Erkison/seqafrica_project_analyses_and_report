projects_dir=/data/seqafrica/projects/

for proj_dir in $(ls -d ${projects_dir}/??_???_????);
    do
	if [[ -f $proj_dir/scripts/run_batch_analysis_v2.sh ]]; then
	    echo -e "\n\nProbably already ran batch analysis in $proj_dir. Skipping..."
	    echo "Please verify"
	else
	    echo -e "\n\n\nStarting batch analysis in $proj_dir"
	    mkdir -p $proj_dir/scripts
	    cp /data/ghru/scripts/run_batch_analysis_v2.sh $proj_dir/scripts
	    sed -i "s|<<DATA_DIR>>|${proj_dir}|" $proj_dir/scripts/run_batch_analysis_v2.sh
	    bash $proj_dir/scripts/run_batch_analysis_v2.sh
	fi
done
