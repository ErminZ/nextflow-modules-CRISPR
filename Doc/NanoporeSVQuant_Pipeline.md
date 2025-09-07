# NextFlow Nanopore SV Quantification pipeline

## Overview
This is a pipeline developed to perform the Nanopore known SV quantification.

## Input
A s3 folder contains all the `fastq` files for a dataset
A s3 folder contains the `fa` reference for blastn
A s3 file: minimap2_fasta_file
A s3 file: minimap2_index_file
A value about amplicon coordinates: amplicon


## Output
A `fastcat` folder contains trimmed reads by length.
A `blastn` folder contains blastn .txt output files, three .txt for read IDs, three subset FASTQ files based on the read IDs files, and a .csv summary for reads filtering stats.
A `MINIMAP2_NANOPORE` folder contains mapping for NHEJ/WT reads.
A `clair3` folcer contains SNVs called for NHEJ/WT reads.

## Usage
The pipeline can be run through the following
```
nextflow run NanoporeSVQuantPip.nf \
		-c NanoporeSVQuant.config \
		--reads [s3 folder path of fastq.gz files] \
		--blastdb [s3 folder path of the .fa file] \
		--outdir [s3 output folder path] \
		-bucket-dir [s3 working folder path] 
```


## Test log
The pipeline has been tested using the following:
```

/home/ubuntu/nextflow run NanoporeSVQuantPip.nf -c NanoporeSVQuant.config \
--reads s3://vorbio-analysis/nanopore/230927-C8667-00703/fastq/ --outdir s3://vorbio-analysis/nanopore/230927-C8667-00703/ \
-bucket-dir s3://vorbio-tower/workingdir/compbioweb/withtower/blastn_sv/ezhao/backbone_230927 

```
Monitor the execution with Nextflow Tower using this URL: http://tower.vorbio.lan/orgs/VorBio/workspaces/CompBioWeb/watch/2Rxo4ckamJHRIv

## Reference generation for BLASTN

### On-target CAR insertion amplicon: 

s3://vorbio-analysis/nanopore/Reference/CARinserted_amplicon_HDR/On-targetCAR_5amplicon_3amplicon_CARinserted_backbone.fa

that has the following 4 componenets: 
    1. On-target CAR insertion amplicon: 
	  
	  Subset on position 21bp - 3336bp exclude PCR primers from CAR inserted sequences genearted by Anne. 
	  
	  CAR inserted sequences = s3://vorbio-analysis/nanopore/Reference/CARinserted_amplicon_HDR/TRAC _ construct KI including amplification primers.fasta
	  
    2. On-target-5-amplicon	
	  Subset on position 21bp - 594bp from CAR inserted sequences.
    3. On-target-3-amplicon
      Subset on position 2366bp - 3336bp from CAR inserted sequences. 
    4. Backbone
       Position 6bp - 454bp annotated as backbone in Nanoplasmid sequence s3://vorbio-analysis/nanopore/Reference/PL230.fasta.   
 
