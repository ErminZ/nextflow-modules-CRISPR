# NextFlow Nanopore Basecalling Modules
## Overview
This is the documentation for all the Modules related to Nanopore Basecalling analysis.

## Module List

### dorado: Run the duplex basecalling using the POD5 files. Input must be
1. `path(pod5_directory)`, a folder contains all the POD5 files for one sample.
2. `val(sample_id)`, a parameter define the biological name of the sample.
3. `val(runid)`, a parameter for NGS run id for output folder structure. 
### samtoolsFASTQ: Convert BAM to FASTQ, and separate duplex and simplex reads. Input must be
1. `path(bam)`, a BAM file for one sample after basecalling process.
2. `val(sample_id)`, a parameter define the biological name of the sample.
