
#!/bin/bash

#USAGE
# collect_files_for_report.sh <projects_dir>

sequencing_dir=/data/ghru/local_sequencing
project_dir=$1 # Has to be a project dir analysed using the /data/ghru/scripts/
project_name=$(basename $project_dir)
report_dir=${project_dir}/${project_name}_report_dir

# echo -e "\nCollecing report files for $project_dir. Please wait..."

mkdir -p $report_dir

# Get list of all fastas (failed and passed)
ls -Rl $project_dir/species_fastas/*  | grep -E 'fasta$' | awk '{print $(NF)}' > $project_dir/all_fasta_lnks.txt
# remove salmonella serovars as these are duplicates of files already in "salmonella_enterica"
sed -i '/salmonella_enterica_subsp._enterica_/d' $project_dir/all_fasta_lnks.txt
all_fastas=$(cat $project_dir/all_fasta_lnks.txt | xargs readlink -f)
rm -f $project_dir/all_fasta_lnks.txt

first="TRUE"
for each in $all_fastas;
do
    run_name=$(echo $each | cut -f5 -d'/')
    seq_id=$(basename $each .fasta)

    # QC report
    if [[ $first == "TRUE" ]]; then
	qc_report_headers=$(head -n1 ${sequencing_dir}/${run_name}/assembly_output/quality_reports/qualifyr_report.tsv \
	    | cut -f1-10,47,48,53,54,57-60)
	# Write header of project_data_file
	echo -e "id\trun\tspecies\tST\tserotype\tamrfinder_output_dir\tphylogeny_output_dir\tmetadata_file\t$qc_report_headers" > ${report_dir}/${project_name}_analysis_data.tsv
    fi
    first="FALSE"
    qc_report=$(grep -w $seq_id ${sequencing_dir}/${run_name}/assembly_output/quality_reports/qualifyr_report.tsv \
      | cut -f1-10,47,48,53,54,57-60)
    species=$(echo "$qc_report" | cut -f5 )
    lower_stripped_spp=$(echo "$species" | tr '[:upper:]' '[:lower:]' | sed 's| |_|g') # convert "Escherichia coli" to "escherichia_coli"
    if [[ "$lower_stripped_spp" == "salmonella_enterica_subsp"* ]]; then
	lower_stripped_spp=salmonella_enterica
    fi
    # ST report
    if [ -f $project_dir/mlst_reports/${lower_stripped_spp}/combined_mlst_report.tsv ]; then
	ST="$(grep -w $seq_id $project_dir/mlst_reports/${lower_stripped_spp}/combined_mlst_report.tsv | cut -f2)"
	if [ "$ST" == "" ]; then ST="ND"; fi # Not determined
    else
	ST="NA" # scheme not available
    fi
    # Serotype
    if [[ "$lower_stripped_spp" == "salmonella_enterica" ]] && [ -f $project_dir/seqsero_output/salmonella_enterica/combined_seqsero_results.tsv ]; then
	serotype="$(grep -w $seq_id $project_dir/seqsero_output/salmonella_enterica/combined_seqsero_results.tsv | cut -f4)"
        if [ "$serotype" == "" ]; then serotype="ND"; fi # Not determined
    elif [[ "$lower_stripped_spp" == "escherichia_coli" ]] && [ -f $project_dir/ectyper_output/escherichia_coli/output.tsv ]; then
        serotype="$(grep -w $seq_id $project_dir/ectyper_output/escherichia_coli/output.tsv | cut -f5)"
        if [ "$serotype" == "" ]; then serotype="ND"; fi # Not determined
    else
	serotype="NA"
    fi
    # AMR report
    if [ -d ${project_dir}/amr_reports/${lower_stripped_spp}/ ]; then
	mkdir -p ${report_dir}/amr_reports/${lower_stripped_spp}/
	cp --no-clobber ${project_dir}/amr_reports/${lower_stripped_spp}/*.tsv ${report_dir}/amr_reports/${lower_stripped_spp}/
	# save amr_output_dir; relative to report_dir so that downstream analysis can be run on any machine once report_dir is copied
	amrfinder_output_dir="amr_reports/${lower_stripped_spp}/"
    else
	amrfinder_output_dir="NA"
    fi

    # SNP report
    if [ -d ${project_dir}/snp_phylogeny_output/${lower_stripped_spp}/ ]; then
	mkdir -p ${report_dir}/phylogeny/${lower_stripped_spp}/
	# get most recent date in the snp_phylo directory
	latest_snp_run=$(bash /data/seqafrica/scripts/get_latest_date_in_dir.sh ${project_dir}/snp_phylogeny_output/${lower_stripped_spp})
	cp --no-clobber ${project_dir}/snp_phylogeny_output/${lower_stripped_spp}/${latest_snp_run}/aligned_pseudogenome.variants_only.treefile \
	    ${report_dir}/phylogeny/${lower_stripped_spp}/
        # calculate snp distances # MOVE THIS TO THE BATCH SCRIPT AND ADD FILE TO CP LINE ABOVE
	if [ ! -f ${report_dir}/phylogeny/${lower_stripped_spp}/snp_distances.tsv ]; then
	    snp-dists -q ${project_dir}/snp_phylogeny_output/${lower_stripped_spp}/${latest_snp_run}/pseudogenomes/aligned_pseudogenome.variants_only.fas > \
                ${report_dir}/phylogeny/${lower_stripped_spp}/snp_distances.tsv
	fi
        # save phylogeny_output_dir; relative to report_dir so that downstream analysis can be run on any machine once report_dir is co$
	phylogeny_output_dir="phylogeny/${lower_stripped_spp}/"
    else
	phylogeny_output_dir="NA"
    fi
    # Metadata
    cp --no-clobber ${project_dir}/*metadata*.csv ${report_dir}/
    metadata_file=$(ls $project_dir/*metadata*.csv | xargs basename)

    # Write out project data file
    echo -e "$seq_id\t$run_name\t$lower_stripped_spp\t$ST\t$serotype\t$amrfinder_output_dir\t$phylogeny_output_dir\t$metadata_file\t$qc_report" >> ${report_dir}/${project_name}_analysis_data.tsv
done

# Collect QC reports for failed samples
bash /data/seqafrica/scripts/collect_qc_files.sh $report_dir

if [ -f ${report_dir}/${project_name}_analysis_data.tsv ]; then
    echo -e "\nSuccessfully created report directory $report_dir\n"
fi

