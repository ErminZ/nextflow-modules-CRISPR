# NextFlow Modules

##### Ermin Zhao
##### 2025

##### Version 2.8.1


## Overview
This is a repo used to hold partial of the Nextflow Modules in CompBio.


## Dependencies
NextFlow >=19.10.0

## Quick Start

### Git clone the repo
```
git clone https://[your_account]@bitbucket.org/vor-compbio/nextflow-modules.git
```
### test the pipeline using QC pipeline
```
cd /workspace/ws2/nextflow-modules/Pipelines/rawQC
nextflow rawQCPip.nf -c rawQCnextflow.config --outdir s3://vorbio-bioinformatics/testdata/NextFlowModule/rawdataQCrun8/ -bucket-dir s3://vorbio-nextflow/cache/rawdataQC/
```

### Run a specific pipeline
A specific pipeline can be ran through the command:
```
nextflow nextflow-modules/Pipelines/[pipelineName]/[pipelineName].nf \
													-c nextflow-modules/Pipelines/[pipelineName]/[pipelineName].config
```



## File Structure Explanation

- **Modules**: Folders holding all Module files.

- **Conf**: Folders holding all basic/universal config for the aws batch setting of each Module, can be directly used to all the pipelines.

- **Example**: An Folder contains a example workflow, pipeline and configure files, built using selected QC and trim modules.

- **Pipelines**: An Folder contains all the prod and dev versions pipelines. Each subfolder represent one pipeline:
	
- **Doc**: An Folder contains all documentation regarding the modules/workflow/pipelines.

## Documentation List

### Modules

- [**QC Modules**](Doc/QCModules.md)


### Pipelines

- [**Nanopore Base Calling Pipeline**](Doc/NanoporeBasecalling_Pipeline.md)
- [**Bulk Repertoire Seq Pipeline**](Doc/BulkRepertoireSeq_Pipeline.md)
- [**Nanopore SV Calling Pipeline**](Doc/NanoporeSVcalling_Pipeline.md)
- [**Amplicon Variant Calling Pipeline**](Doc/AmpliconVariantCalling_Pipeline.md)

### Testing
- [**Testiing EC2 mechine**](Doc/EC2_Testing.md)

### AWS Batch Job Queue
- [**Guideline of Choosing Different AWS Job Queues**](Doc/GuidelineofJobQueues.md)


