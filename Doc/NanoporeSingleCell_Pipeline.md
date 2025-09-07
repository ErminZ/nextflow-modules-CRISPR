# NextFlow Single cell pipeline

## Overview
This is a pipeline developed to perform the Nanopore Single cell cDNA data.

## Input
A s3 folder contains all the `fastq` files for a dataset
A s3 folder contains the reference files

## Output
A `sample_id` folder contains output files in each sample. The `sample_id` is the same as the name of input fastq file. 
A `execution` folder contains logs.
A wf-single-cell-report.html contains the default report.

## Usage
The pipeline can be run through the following
```
nextflow run NanoporeSingleCellPip.nf \
		-c NanoporeSingleCell.config \
		--fastq [s3 folder path of fastq.gz files] \
		--ref_genome_dir [s3 folder path of reference fa files] \
		--outdir [s3 output folder path] \
		-bucket-dir [s3 working folder path] 
```


## Test log
The pipeline has been tested using the following:
```

nextflow run NanoporeSingleCellPip.nf -c NanoporeSingleCell.config \
--fastq s3://vorbio-sequencing/minion01/20240315_1234_MN43115_FAY24486_19EC140B/2.5.1/guppy/JD-Patient_46-6D-20240315_R1_001.fastq.gz \
--ref_genome_dir s3://vorbio-bioinformatics/efs/reference/genome/hg38/cellranger/refdata-gex-GRCh38-2020-A/ \
--out_dir s3://vorbio-analysis/nanopore/240315-C140B-00675/nanopore-single-cell_v1/ \ 
-bucket-dir s3://vorbio-analysis.dev/tempdir/ermin/cDNA/ \
--matrix_min_genes 1 --kit_name 5prime --kit_version v1 --matrix_min_cells 1
```
