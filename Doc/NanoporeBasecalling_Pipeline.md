# NextFlow Basecalling  pipeline

## Overview
This is a pipeline developed to perform the Nanopore Basecalling Guppy using raw electric signals in POD5 format.
The currect version is using Dorado basecaller that replace Guppy basecaller.

## Input
A s3 folder contains all the raw `.pod5` files for a dataset

## Analysis Used
- Dorado version 0.7.1
- Dorado version 0.5.2
-  Guppy version 6.4.6 

## Output
Both verstions have A `fastq` folder contains one `fastq.gz` from Guppy in each sample.
The Dorado version has a BAM output and a read length/quality summary.txt file.


## Usage
The pipeline can be run through the following
```
nextflow run NanoporeBasecallingPip.nf \
		-c NanoporeBasecalling.config \
		--pod5dir [s3 folder path of .pod5, e.g, s3://vorbio-sequencing/minion01/20230809_1255_MN43115_FAW10011_B3B6TEST/POD5/] \
		--outdir [s3 output folder path] \
		--runid [NGS Run ID] \
		--sample_id [Name of the sample] \
		-bucket-dir [s3 working folder path] 
```

- reads: input S3 folder of `.pod5` files
- outdir: output S3 folder for holding the pipeline output file
- runid: the default output folder name generated from Nanopore sequencer. The default structure example is `20230809_1255_MN43115_FAW10011_B3B69C30`.
- sample_id: sample name. For multiplexing sample, one runid has multiple sampleid (up to 12).


## Test log
The pipeline has been tested using the following:
### Dorado V0.7 and samtoolsFASTQ
Decrease conversion time from BAM to FASTQ and use CPU queue to decrease cost.

```
nextflow run NanoporeBaseCalling/NanoporeBasecallingPip.nf \
--outdir s3://vorbio-sequencing/minion01/ \
--pod5dir s3://vorbio-sequencing/minion01/20240920_1341_MN43115_FAZ36134_91188FAF/POD5/ \
--runid 20240920_1341_MN43115_FAZ36134_91188FAF \
--sample_id LO-EXP24001105OT500-20240920 \
-bucket-dir s3://vorbio-tower/workingdir/compbioweb/withtower/NanoporeBasecalling/lorr@vorbio.com/Minion01_20240920_1341_MN43115_FAZ36134_91188FAF/ \
-c NanoporeBaseCalling/NanoporeBasecalling.config -name doradov7_20240920_3 -with-tower 'http://tower.vorbio.lan/api'
```

### Dorado V0.7
```
nextflow run Pipelines/NanoporeBaseCalling/NanoporeBasecallingPip.nf -c Pipelines/NanoporeBaseCalling/NanoporeBasecalling.config \
--sample_id 230809_whole_dorado_v7 --runid 20230809_1255_MN43115_FAW10011_b3b69c30 --outdir s3://vorbio-analysis/nanopore/230809-69C30-00535/ \
--pod5dir s3://vorbio-sequencing/minion01/20230809_1255_MN43115_FAW10011_b3b69c30/POD5/ -bucket-dir s3://vorbio-tower/workingdir/compbioweb/withtower/dorado/ermin/basecalling/20230809_HDR/ \
-name dorado_v7_230809_9 -with-tower 'http://tower.vorbio.lan/api'
```
Monitor the execution with Nextflow Tower using this url http://tower.vorbio.lan/orgs/VorBio/workspaces/CompBioWeb/watch/1VdF8EEHTv9gRg

### Dorado V0.6
```
nextflow run Pipelines/NanoporeBaseCalling/NanoporeBasecallingPip.nf -c Pipelines/NanoporeBaseCalling/NanoporeBasecalling.config \
--sampleid 240315-675_cDNA_46_6d --runid 20240315_1234_MN43115_FAY24486_19EC140B --outdir s3://vorbio-analysis.dev/ermin_test/TEST/ \
--pod5dir s3://vorbio-sequencing/minion01/20240315_1234_MN43115_FAY24486_19EC140B/POD5/ -bucket-dir s3://vorbio-analysis.dev/ermin_test/workspace/ \
-name dorado_test_cDNA_240315_3 -with-tower 'http://tower.vorbio.lan/api'
```
Dorado logs with Nextflow Tower using this URL: http://tower.vorbio.lan/orgs/VorBio/workspaces/CompBioWeb/watch/5zs66J94dWt1tO 

### Guppy
```
nextflow run NanoporeBasecallingPip.nf -c NanoporeBasecalling.config --sampleid TestSample1 --pod5_directory s3://vorbio-sequencing/minion01/20230809_1255_MN43115_FAW10011_B3B6TEST/POD5/ --outdir s3://vorbio-sequencing/minion01/20230809_1255_MN43115_FAW10011_B3B6TEST/fastq/ --id 20230809_1255_MN43115_FAW10011_TEST -bucket-dir s3://vorbio-analysis.dev/ermin_test/workspace/ 

```
