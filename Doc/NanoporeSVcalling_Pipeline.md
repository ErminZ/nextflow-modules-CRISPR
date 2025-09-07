# NextFlow SV calling pipeline

## Overview
This is a pipeline developed to perform the Nanopore SV calling.

## Input
A s3 folder contains all the `fastq` files for a dataset


## Output
A `MINIMAP2_NANOPORE` folder contains bam files in each sample.
A `sniffles2` folder contains vcf files in each sample.

## Usage
The pipeline can be run through the following
```
nextflow run NanoporeSVCallingPip.nf \
		-c NanoporeSVCalling.config \
		--reads [s3 folder path of fastq.gz files] \
		--outdir [s3 output folder path] \
		-bucket-dir [s3 working folder path] 
```


## Test log
The pipeline has been tested using the following:
```

nextflow run NanoporeSVCallingPip.nf -c NanoporeSVCalling.config -bucket-dir s3://vorbio-nextflow-cache/testSV/ --reads s3://vorbio-sequencing/nano/testSV/ --outdir s3://vorbio-analysis.dev/ruijiatest/testsv_1129/

```
