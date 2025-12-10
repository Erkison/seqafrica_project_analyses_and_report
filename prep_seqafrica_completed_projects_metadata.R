library(tidyverse)
library(magrittr)
require(glue)

analysis_dir <- "~/projects_and_data_dir/ghru/analyses/local_seq_projects/"

# Save list of prev projects in dir: Looks for dirs in the format AB_CDE_1234
prev_completed_projects <- dir(analysis_dir, pattern = ".{2}_.{3}_[0-9]{4}")

#---------------------------------------------------
# READ IN METADATA SHEETS
# Read in project list (list of ids sequenced per project; SUBMISSION_ISOLATE_ID column matched to "Alternative sample id" in seqafrica_metadata_sheet)
seqafrica_projects_data <- googlesheets4::read_sheet("https://docs.google.com/spreadsheets/d/10twCyxqGhIm4cGdHo_H4elHUFNnuwP_qgEa33OUkbv0", col_types = "c") 
# Read in project metadata
seqafrica_metadata_sheet <- googlesheets4::read_sheet("https://docs.google.com/spreadsheets/d/1FhSPMtAqQyoYharWyTl_NTJf9jOW-coLyOW_HB4-ZXE", col_types = "c", col_names = TRUE, skip = 1)  

#---------------------------------------------------
# SUBSET COMPLETED PROJECTS 
# i.e projects that satisfy the following conditions:
# 1. project_id, ISOLATE_ID, and SUBMISSION_ISOLATE_ID fields filled in seqafrica_projects_data 
# 2. "SUBMISSION_ISOLATE_ID" in seqafrica_projects_data == "Alternative sample id" in seqafrica_metadata_sheet
sequenced_projects_metadata <- seqafrica_projects_data %>% 
  filter(!is.na(project_id)) %>% 
  filter(!is.na(ISOLATE_ID)) %>% 
  filter(!is.na(SUBMISSION_ISOLATE_ID)) %>% 
  select(-c(Investigator, VITEK_ID)) %>% 
  left_join(seqafrica_metadata_sheet, 
            by = c("SUBMISSION_ISOLATE_ID" = "Alternative sample id", 
                   "project_id")) %>% 
  select(1:37)

#---------------------------------------------------
# Save list of completed projects
sequenced_projects <- unique(sequenced_projects_metadata$project_id)
write_lines(sequenced_projects, file = paste0(analysis_dir,"completed_seqafrica_projects.txt"))

project_dirs <- file.path(analysis_dir, sequenced_projects) 

for ( proj in sequenced_projects ) {
  if ( proj %in% prev_completed_projects ) {
    print(paste0("Already completed", " ", proj))
  } else {
      print(glue::glue("Collecting {proj} data"))
      # Create directories for each project
      proj_dir <- project_dirs[str_ends(project_dirs, proj)]
      # print(proj_dir)
      dir.create(proj_dir)
      # save each project's metadata and list of sequence ids
      mtdata <- sequenced_projects_metadata %>% 
        filter(project_id == proj) %>% 
        select(-c(project_id)) %>% 
        rename("id" = "ISOLATE_ID")
      # remove non_unique rows
      mtdata <- data.frame(id=as.character(unique(mtdata$id))) %>% left_join(distinct(mtdata), by = c("id")) 
      # write output files
      write.table(mtdata, file = paste0(analysis_dir,"/",proj,"/", proj, "_metadata.csv"),
                  na="", sep = ",", row.names=FALSE)
      write_lines(mtdata$id, file = paste0(analysis_dir,"/",proj,"/", proj, "_ids.txt"))
  }
}

# clean up
rm(proj_dir, mtdata, proj) 










  