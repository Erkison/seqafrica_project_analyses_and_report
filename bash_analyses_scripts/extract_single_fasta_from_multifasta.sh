#!/bin/bash

multifasta_file=$1

cat $multifasta_file | awk '{
        if (substr($0, 1, 1)==">") {filename=(substr($0,2) ".fasta")}
        print $0 >> filename
        close(filename)
}'
