# R functions
require(tidyverse) # data manipulation
require(magrittr)
require(ggplot2) # plots
require(ggthemes) # plots formatting
require(ape) # phylo trees


binary_colours_yes_no <- c("#2959BC", "#BFBFBF")
binary_colours_names <- c("#ce5a57", "#31a2ac")
# https://learnui.design/tools/data-color-picker.html
colour_scheme <- c("#58508d", "#bc5090", "#ff6361", "#ffa600", "#000000",
                   "#E69F00", "#56B4E9", "#009E73", "#F0E442", "#0072B2",
                   "#D55E00", "#CC79A7")



# Adding colours for Microreact
add_colours_for_microreact <-  function(wide_yes_no_data, 
                                        yes_colour=binary_colours_yes_no[1], 
                                        no_colour=binary_colours_yes_no[2]) {
  # make long
  long_data <- 
    wide_yes_no_data %>% 
    pivot_longer(-id, names_to = "gene", values_to = "presence")
  # add a column for gene__colour
  long_data %<>% 
    mutate(gene__colour = stringr::str_c(gene, "__colour"))
  # add values for colour
  long_data %<>% 
    mutate(colour = if_else(presence == "no", no_colour, yes_colour))
  # pivot the gene and gene data into wide format
  long_data_with_gene <- long_data %>% 
    dplyr::select(id, gene, presence)
  wide_data_with_gene <- long_data_with_gene %>%
    pivot_wider(names_from = c(gene), values_from =c (presence))
  # pivot the gene__colour and colour data into wide format
  long_data_with_colour <- long_data %>% 
    dplyr::select(id, gene__colour, colour)
  wide_data_with_colour <- long_data_with_colour %>%
    pivot_wider(names_from = c(gene__colour), values_from =c (colour))
  # merge the two wide tables
  wide_coloured_data <- wide_data_with_gene %>%
    dplyr::left_join(wide_data_with_colour, by = "id")
  # sort columns
  colnames_without_id <- sort(setdiff(colnames(wide_coloured_data), c("id")))
  wide_coloured_data %<>% dplyr::select(id, all_of(colnames_without_id))
  wide_coloured_data
}

# Adding colours for Phandango
add_colours_for_phandango <-  function(wide_yes_no_data, yes_colour=binary_colours_yes_no[1]) {
  # make long
  long_data <- 
    wide_yes_no_data %>% 
    pivot_longer(-id, names_to = "gene", values_to = "presence")
  # add a column for gene:colour
  long_data %<>% 
    mutate("gene:colour" = stringr::str_c(gene, ":colour"))
  # add values for colour
  long_data %<>% 
    mutate(colour = if_else(presence == "no", "#FFFFFF", yes_colour))
  # pivot the gene and gene data into wide format
  long_data_with_gene <- long_data %>% 
    dplyr::select(id, gene, presence)
  wide_data_with_gene <- long_data_with_gene %>%
    pivot_wider(names_from = c(gene), values_from =c (presence))
  # pivot the gene:colour and colour data into wide format
  long_data_with_colour <- long_data %>% 
    dplyr::select(id, "gene:colour", colour)
  wide_data_with_colour <- long_data_with_colour %>%
    pivot_wider(names_from = c("gene:colour"), values_from =c (colour))
  # merge the two wide tables
  wide_coloured_data <- wide_data_with_gene %>%
    dplyr::left_join(wide_data_with_colour, by = "id")
  # sort columns
  colnames_without_id <- sort(setdiff(colnames(wide_coloured_data), c("id")))
  wide_coloured_data %<>% dplyr::select(id, all_of(colnames_without_id))
  wide_coloured_data
}


annotate_ariba_long_amr_data <- function(ariba_long_amr_data, ncbi_acquired_gene_metadata, subclass_groups){
  annotated_acquired_amr_data <- ariba_long_amr_data %>%
    left_join(ncbi_acquired_gene_metadata, by = "refseq_nucleotide_accession")
  # Some determinants do not have alleles and therefore the allele and gene_family should be merged into one column where allele does not exist. THe coalesce function can be used for this
  annotated_acquired_amr_data %<>% dplyr::mutate(gene = dplyr::coalesce(allele, gene_family)) %>%
    select(-c(allele, gene_family))
  
  # use this to merge subclasses
  annotated_acquired_amr_data  %<>% 
    dplyr::left_join(subclass_groups %>% select(-class), by = "subclass") %>%
    dplyr::select(-subclass) %>%
    dplyr::rename(subclass = grouped_subclass)
  
  # Sometimes the class doesn’t have a subclass. Therefore these columns should be combined using the coalesce function again.
  # Also, report all aminoglycoside subclasses as "aminoglycoside" for simplicity
  annotated_acquired_amr_data %<>% dplyr::mutate(
    class = if_else(class == "AMINOGLYCOSIDE", "AMINOGLYCOSIDE", dplyr::coalesce(subclass, class))
    ) %>% 
    select(id,gene,class)
  
  return(annotated_acquired_amr_data)
}

# Function to read in and parse AMR finder plus data into df
parse_amrfinderplus_data <- function(amrfinder_output_dir){
  amrfinderplus_raw_data <- list.files(path = amrfinder_output_dir,
                                       pattern = "*.tsv", 
                                       full.names = T) %>% 
    map_df(~read_tsv(., col_types = cols(.default = "c"))) %>% 
    rename("id" = "Name") %>% 
    rename("ref_coverage" = "% Coverage of reference sequence") %>% 
    rename("ident" = "% Identity to reference sequence") %>% 
    filter(Scope == "core") %>% 
    filter(`Element type` == "AMR") # exclude non-AMR genes like QACs
  
  amrfinderplus_data <- amrfinderplus_raw_data %>% na_if("NA") %>%
    # filter(ident > 90) %>% 
    rename("gene" = "Gene symbol") %>% 
    rename("class" = "Class") %>% 
    rename("subclass" = "Subclass") %>% 
    rename("refseq_nucleotide_accession" = "Accession of closest sequence") %>% 
    # report all aminoglycoside subclasses as aminoglycoside for simplicity 
    # and use class info for rows with no subclass info (coalesce function)
    dplyr::mutate(class = if_else(
      class == "AMINOGLYCOSIDE", "AMINOGLYCOSIDE", dplyr::coalesce(subclass, class))
    ) %>% 
    select(id, gene, class)
  return(amrfinderplus_data)
}

summarise_long_amr_data <- function(long_amr_data) {
  # Many samples will have more than one determinant for some classes. These should be combined before returning the data frame to wide format of one row per sample.
  
  # In the final data we will want something for every sample even if it’s empty. This is the purpose of the final left join
  
  # Use group_by and summarise functions to collapse multiple occurences of genes in the same class
  long_amr_data_by_class <- long_amr_data %>% dplyr::group_by(id, class) %>%
    dplyr::summarise(gene = paste0(gene, collapse = ','))
  
  # Use group_by and summarise functions to collapse multiple occurences of classes with the same gene
  long_amr_data_by_gene <- long_amr_data %>% dplyr::group_by(id, gene) %>%
    dplyr::summarise(class = paste0(class, collapse = ','))
  
  # pivot this data back to wide format
  wide_amr_data_by_class <- long_amr_data_by_class %>% 
    pivot_wider(names_from = c(class), values_from =c (gene))
  
  wide_amr_data_by_gene <- long_amr_data_by_gene %>% 
    pivot_wider(names_from = c(gene), values_from =c (class))
  # 
  # # ensure all samples have data
  # wide_amr_data_by_class <- acquired_amr_data %>% dplyr::select(id) %>% 
  #   dplyr::left_join(wide_amr_data_by_class, by = "id")
  # 
  # wide_amr_data_by_gene <- acquired_amr_data %>% dplyr::select(id) %>% 
  #   dplyr::left_join(wide_amr_data_by_gene, by = "id")
  
  # Remove NA columns if exist
  if("NA" %in% names(wide_amr_data_by_class)) {
    wide_amr_data_by_class %<>% dplyr::select(-c("NA"))
    wide_amr_data_by_gene %<>% dplyr::select(-c("NA"))
  }
  
  return(
    list(
      "wide_annotated_acquired_amr_data_by_class" = wide_amr_data_by_class, 
      "wide_annotated_acquired_amr_data_by_gene" = wide_amr_data_by_gene
      )
  )
}


# function to change empty cells to no and cells with data to yes
convert_wide_data_to_presence_absence <- function(wide_data){
  wide_data %>%
    mutate(across(setdiff(colnames(.), c("id")), ~replace(., !is.na(.) , "yes"))) %>% # replace all non-NAs with "yes" except in id column
    mutate(across(setdiff(colnames(.), c("id")), ~replace(., is.na(.) , "no"))) # replace all NAs with "no"
}


#Plot classes function
plot_amr_classes_by_top_n_genes_for_report <- function(amr_class_data, plot_title, top_n_genes = 3){
  num_isolates = nrow(amr_class_data)
  num_var = ncol(amr_class_data)
  
  # pivot longer
  long_data <- amr_class_data %>% 
    pivot_longer(-id, names_to = "class", values_to = "genes") %>% drop_na(genes) 
  
  # count and reorder classes
  class_count <- long_data %>% 
    count(class, name = "class_count") %>% 
    slice_max(class_count, n = nrow(.)) # Order by count

  # get top count of gene patterns for each class
  top_counts <- long_data %>% group_by(class, genes) %>% 
    summarise(count = n()) %>% slice_max(n = top_n_genes, order_by = count)
  # get the list of top n genes in each class
  top_count_genes <- top_counts %>% pull(genes)
  # mutate genes to be other if not in top n (3) genes
  long_data  %<>% mutate(genes = if_else(genes %in% top_count_genes, genes, 'Other genes')) # %>% 
    # mutate(class = fct_relevel(class, class_count$class)) # reorder classes by count
  # get the counts for each gene/other by class
  class_by_gene_counts  <- long_data %>% group_by(class, genes) %>% summarise(count = n())
  # Get unique colours
  get_colours <- colorRampPalette(colour_scheme) 
  # https://learnui.design/tools/data-color-picker.html
  unique_colors <- c("#808080", get_colours(length(unique(class_by_gene_counts$genes))))
  
  # Make Plot 
  class_by_top_n_genes_plot <- class_by_gene_counts %>% 
    ggplot(aes(x=class, y=count, group = class)) + 
    geom_col(aes(fill=genes)) + 
    scale_fill_manual(values = unique_colors) + 
    theme_few() + 
    theme(axis.text.x = element_text(angle = 270, vjust=0.5, hjust=0, size = 8)) +
    theme(axis.text.y = element_text(size = 8)) +
    # Add bar totals from aggregated totals in class_count df
    # geom_text(aes(class, class_count, label = class_count, fill = NULL), data = class_count, vjust=-0.5) +
    # Label the stacks with numbers. Add the group aesthetic to the ggplot() call to treat all stacks as the same
    #geom_text(aes(label=count),size = 4, position = position_stack(vjust = 0.5, reverse = TRUE)) +
    theme(legend.position = "right") +
    theme(legend.title = element_text(colour="black", size=8, face="bold")) +
    theme(legend.text = element_text(colour="black", size=8)) +
    labs(title = plot_title, x = "AMR classes", y = "Number of isolates") +
    theme(plot.title = ggtext::element_markdown())  # Use markdown rendering for title text
    # annotate(geom="text", x=num_var - (25/100*num_var), y=num_isolates - (10/100*num_isolates), 
    #          label=sprintf("No isolates with resistance determinants = %s", num_isolates), 
    #          color="black")
  
  return(class_by_top_n_genes_plot)
}

#Plot genes function
plot_amr_genes_by_class <- function(amr_gene_data, plot_title) { 
  num_isolates = nrow(amr_gene_data)
  num_var = ncol(amr_gene_data)
  # set colours
  # Get unique colours
  cat_colours <- colorRampPalette(colour_scheme) 
  # https://learnui.design/tools/data-color-picker.html
  
  # count and reorder
  AMR_gene_count <- amr_gene_data %>% 
    pivot_longer(-id, names_to = "metric", values_to = "value") %>% drop_na(value) %>% 
    count(metric, name = "metric_count") %>% slice_max(metric_count, n = nrow(.))
  # plot
  long_data <- amr_gene_data %>% 
    pivot_longer(-id, names_to = "metric", values_to = "antibiotic_class") %>% drop_na(antibiotic_class) %>% 
    mutate(metric = fct_relevel(metric, AMR_gene_count$metric)) 
  amr_gene_plot <- long_data %>% 
    ggplot(aes(x=metric)) + 
    geom_bar(aes(fill = antibiotic_class)) + 
    scale_fill_manual(values = cat_colours(length(unique(long_data$antibiotic_class))))  + 
    theme_few() + 
    theme(axis.text.x = element_text(angle = 270, vjust=0.5, hjust=0, size = 16)) +
    theme(axis.text.y = element_text(size = 16)) +
    geom_text(stat='count', aes(label=after_stat(count)), vjust=-0.5) +
    theme(legend.position = "bottom") +
    theme(legend.title = element_text(colour="black", size=16, face="bold")) +
    theme(legend.text = element_text(colour="black", size=14)) +
    labs(title = plot_title, x = "AMR genes", y = "Number of isolates") +
    theme(plot.title = ggtext::element_markdown()) + # Use markdown rendering for title text
    annotate(geom="text", x=num_var - (25/100*num_var), y=num_isolates - 5, 
             label=sprintf("Number of isolates = %s", num_isolates), 
             color="black")
}

# Plot STs 
plot_st <- function(mlst_data, plot_title){
  # count STs
  ST_counts <- mlst_data %>% 
    count(ST, name="ST_count") %>% 
    dplyr::mutate(ST_proportion = ST_count/nrow(mlst_data)) %>% 
    dplyr::slice_max(ST_count, n = nrow(mlst_data))
  # set plot variables
  y_max = max(ST_counts$ST_count)
  x_max = length(unique(ST_counts$ST))
  num_isolates = nrow(mlst_data)
  # reorder data and plot
  ST_counts %>% mutate(ST = fct_relevel(ST, ST_counts$ST)) %>% # order by st count
    ggplot(aes(x=ST, y=ST_count)) + geom_col() +
    theme_few() + 
    theme(axis.text.x = element_text(angle = 270, vjust=0.5, hjust=0, size=12)) +
    theme(axis.text.y = element_text(size=12)) +
    theme(legend.position = "right") +
    theme(legend.title = element_text(colour="black", size=10, face="bold")) +
    theme(legend.text = element_text(colour="black", size=10)) +
    labs(title = plot_title, x = "Sequence types (ST)", y = "Number of isolates") +
    theme(plot.title = ggtext::element_markdown()) + # Use markdown rendering for title text
    annotate(geom="text", x=x_max - (15/100*x_max), y=y_max - (15/100*y_max),
             label=sprintf("Number of isolates = %s", num_isolates),
             color="black") +
    scale_y_continuous(breaks=seq(0, y_max, by = 2))
}

# TODO Add group name as variable and remove hardcoded "serogroup" or "ST"
plot_group <- function(mlst_data, plot_title){
  # count STs
  ST_counts <- mlst_data %>% 
    count(ST, name="ST_count") %>% 
    dplyr::mutate(ST_proportion = ST_count/nrow(mlst_data)) %>% 
    dplyr::slice_max(ST_count, n = nrow(mlst_data))
  # set plot variables
  y_max = max(ST_counts$ST_count)
  x_max = length(unique(ST_counts$ST))
  num_isolates = nrow(mlst_data)
  # reorder data and plot
  ST_counts %>% mutate(ST = fct_relevel(ST, ST_counts$ST)) %>% # order by st count
    ggplot(aes(x=ST, y=ST_count)) + geom_col() +
    theme_few() + 
    theme(axis.text.x = element_text(angle = 270, vjust=0.5, hjust=0)) +
    theme(legend.position = "right") +
    theme(legend.title = element_text(colour="black", size=10, face="bold")) +
    theme(legend.text = element_text(colour="black", size=8)) +
    labs(title = plot_title, x = "Serogroup", y = "Number of isolates") +
    annotate(geom="text", x=x_max - (15/100*x_max), y=y_max - (15/100*y_max),
             label=sprintf("Number of isolates = %s", num_isolates),
             color="black") +
    scale_y_continuous(breaks=seq(0, y_max, by = 2))
}


# Plot virulence or plasmid data function
plot_virulence_or_plasmid_data <- function(presence_absence_data, plot_title, label_for_x_axis){
  num_isolates <- nrow(presence_absence_data)
  num_var <- ncol(presence_absence_data)
  # trick for re-ordering plot in descending order
  gene_count <- presence_absence_data %>%
    pivot_longer(-id, names_to = "metric", values_to = "genes") %>% 
    filter(genes != "no") %>% 
    count(metric, name = "metric_count") %>% slice_max(metric_count, n = nrow(.))
  y_max = max(gene_count$metric_count)
  # plot of antibiotic classes
  gene_plot <- presence_absence_data %>% 
    pivot_longer(-id, names_to = "metric", values_to = "gene") %>% 
    filter(gene != "no") %>% 
    mutate(metric = fct_relevel(metric, gene_count$metric)) %>% 
    ggplot(aes(x=metric)) + 
    geom_bar(aes(fill=gene)) + # remove "fill=factor(gene" to plot just classes
    theme_few() + 
    theme(axis.text.x = element_text(angle = 270, vjust=0.5, hjust=0)) +
    theme(legend.position = "bottom") +
    theme(legend.title = element_text(colour="black", size=10, face="bold")) +
    theme(legend.text = element_text(colour="black", size=8)) +
    # scale_fill_discrete("AMR Genes") +
    labs(title = plot_title, x = label_for_x_axis, y = "Number of Isolates") +
    theme(plot.title = ggtext::element_markdown()) + # Use markdown rendering for title text
    annotate(geom="text", x=num_var - (15/100*num_var), y=y_max - 5, 
             label=sprintf("Number of isolates = %s", num_isolates), 
             color="black")
}

# Make microreact project
make_microreact_with_r <- function(access_token, newick_tree_file, metadata_file, project_name="My new project") {
  # required libs
  library(httr)
  library(tidyverse)
  library(jsonlite)
  # access token
  access_token <- access_token
  # data
  metadata_string <- read_file(metadata_file)
  tree_string <- read_file(newick_tree_file)

  body_lst = list('name' = project_name, 
                  'data' = metadata_string,
                  'tree' = tree_string
  ) 
  convert_data_to_microreact_format <- function() { 
    resp <- httr::POST(url = 'https://microreact.org/api/schema/convert',
                                body = jsonlite::toJSON(body_lst, auto_unbox = TRUE, pretty = T),
                                httr::add_headers("Accept" = 'application/json'), 
                                httr::content_type('application/json'))
    # Check that response is not error and type is json
    if ( http_error(resp) || http_type(resp) != "application/json" ) {
      stop("Failed to convert the data provided to microreact format. Please check data")
    } else {
      return(content(resp, as="text"))
    }
  }
  microreact_json <- convert_data_to_microreact_format()
  
  # make microreact project
  response = httr::POST(url = 'https://microreact.org/api/projects/create/',
                        body =  microreact_json,
                        httr::add_headers("Accept" = 'application/json'), 
                        httr::add_headers("Access-Token" = access_token),
                        httr::content_type('application/json'))
  if ( http_error(response) ) {
    stop(paste0("Failed to create microreact project. Error code: ", status_code(response)))
  } else {
    return(content(response)$url)
  }
  
}

rename_long_amr_class_names <- function(long_name, short_name) {
  if (any(grepl(
    long_name,
    names(wide_annotated_acquired_amr_data_by_class)))) {
    # rename the column in the amr_data_by_class df
    wide_annotated_acquired_amr_data_by_class %<>% 
      rename(!!short_name := long_name) # Because we need the value of short name, not literal "short_name
    # replace all occurrences in the amr_data_by_gene_df
    wide_annotated_acquired_amr_data_by_gene %<>%
      mutate(across(
        setdiff(colnames(.), c("id")), ~replace(., 
                                                . == long_name ,
                                                short_name)))
  }
  return(list(
    "wide_annotated_acquired_amr_data_by_class" = wide_annotated_acquired_amr_data_by_class, 
    "wide_annotated_acquired_amr_data_by_gene" = wide_annotated_acquired_amr_data_by_gene))
}
