#!/usr/local/bin/Rscript

library("optparse")
# Set path to pandoc
# Use Sys.getenv("RSTUDIO_PANDOC") in Rstudio to get this path
Sys.setenv(RSTUDIO_PANDOC="/Applications/RStudio.app/Contents/MacOS/pandoc")


# args
option_list = list(
  make_option(c("-d", "--report_files_dir"), type="character", default=NULL, 
              help="path to report files directory", metavar="character"),
  make_option(c("-f", "--data_file"), type="character", default=NULL, 
              help="project data file name", metavar="character"),
  make_option(c("-p", "--project_id"), type="character", default=NULL, 
              help="project id [format=AA_BBB_1234]", metavar="character"),
  make_option(c("-m", "--rmarkdown_template"), type="character", 
              default="~/projects_and_data_dir/code/bioinformatics_scripts/generate_sequencing_reports/project_report_main.Rmd", 
              help="path to rmarkdown template [default= %default]", 
              metavar="character")
); 
opt_parser = OptionParser(option_list=option_list);
opt = parse_args(opt_parser);

# Check args
if (is.null(opt$report_files_dir) || is.null(opt$data_file) || is.null(opt$project_id)){
  print_help(opt_parser)
  stop("The three arguments must be supplied", call.=FALSE)
} 


report_files_dir = opt$report_files_dir
data_file = opt$data_file
project_id = opt$project_id


markdown_file <- opt$rmarkdown_template


render_report = function(markdown_file, data_file, project_id, report_files_dir) {
  rmarkdown::render(
    markdown_file, params = list(
      data_file = data_file,
      project_id = project_id,
      report_files_dir = report_files_dir
    ),
    output_file = file.path(report_files_dir, paste0(project_id,"_report.html")),
    output_format = 'html_document'
  )
  # Uncomment if you want to render as docx (formatting may be distorted, especially for figures)
  # rmarkdown::render(
  #   markdown_file, params = list(
  #     data_file = data_file,
  #     project_id = project_id,
  #     report_files_dir = report_files_dir
  #   ),
  #   output_file = file.path(report_files_dir, paste0(project_id,"_report.docx")),    
  #   output_format = 'word_document'
  # )
}

# Generate project report
render_report(markdown_file = markdown_file,
              data_file = data_file,
              project_id = project_id,
              report_files_dir = report_files_dir
)


