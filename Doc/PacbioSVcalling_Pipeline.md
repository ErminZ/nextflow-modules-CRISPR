# NextFlow SV calling pipeline for PacBio long read data

## Overview
This is a pipeline developed to perform the PacBio SV calling.

## Input
A s3 folder contains all the `bam` files for a dataset


## Output
A `PBMM2_PACBIO` folder contains bam files in each sample.

A `pbsv` folder contains vcf files in each sample.

A `sniffles2` folder contains vcf files in each sample.

## Usage
The pipeline can be run through the following
```
nextflow run NanoporeSVCallingPip.nf \
		-c NanoporeSVCalling.config \
		--reads [s3 folder path of bam files] \
		--outdir [s3 output folder path] \
		-bucket-dir [s3 working folder path] 
```


## Test log
The pipeline has been tested using the following:
```

nextflow run PacbioSVCallingPip.nf -c PacbioSVCalling.config -bucket-dir s3://vorbio-nextflow-cache/PacbioSVCalling_test/ --reads s3://vorbio-analysis.dev/ermin_test/data_test/ --outdir s3://vorbio-analysis.dev/ermin_test/

```

