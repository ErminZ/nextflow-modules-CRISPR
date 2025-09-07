# NextFlow Mapping Modules

## Overview
This is the documentation for all the Modules related to data Mapping

## Module List
- **MINIMAP2_SE**: Mapping genome editing combined sequencing reads (SE) using minimap2. Input must be fastq file or fastq.gz file passed by `Channel.fromPath()`.

- **MINIMAP2_PE**: Mapping genome editing combined sequencing reads (PE) using minimap2. Input must be fastq file or fastq.gz file passed by `Channel.fromFilePairs()`.


- **SORT_ALIGNED_BAM**: Run samtools to sort bam file. Input must be `Channel.fromPath(BAM FILE)`.



