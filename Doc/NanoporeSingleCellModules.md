# Nanopore Single cell workflow

Identification of cell- and UMI barcodes from single-cell sequencing.

## Overview

This workflow extracts cell barcodes and UMIs from [10x](https://www.10xgenomics.com/)-generated single cell libraries.


In brief, the workflow does the following:

+ Adapter identification, fused read splitting and stranding.
+ Mapping of reads to genomic reference.
+ Gene and transcript read assignment.
+ Cell barcode and UMI extraction and correction.
+ Generation of gene and transcript count matrices for unique UMIs.
+ Tagging BAM files with cell barcodes and UMIs.
+ Calculation of library saturation.

The isoform selection procedure used in this workflow was adapted from that found in the [FLAMES](https://github.com/LuyiTian/FLAMES) 
package.

## Pipeline overview
### Input 

1. `--fastq`, raw reads in FASTQ as input;
2. `--ref_genome_dir`, reference for alingment;
3. `--kit_name 5prime --kit_version v1`, the 10X single cell kit used.


## Outputs

Outputs files may be aggregated including information for all samples or provided per sample. Per-sample files will be prefixed with respective aliases and represented below as {{ alias }}.

| Title | File path | Description | Per sample or aggregated |
|-------|-----------|-------------|--------------------------|
| workflow report | ./wf-single-cell-report.html | Report for all samples | aggregated |
| Concatenated sequence data | ./fastq_ingress_results/reads/{{ alias }}.fastq.gz | Per sample reads concatenated in a single FASTQ file. | per-sample |
| Results summaries | ./{{ alias }}/{{ alias }}.config_stats.json | Results summaries including adapter configuration numbers. | per-sample |
| Gene expression counts | ./{{ alias }}/{{ alias }}.gene_expression.counts.tsv | Gene x cell expression matrix. | per-sample |
| Processed gene expression counts | ./{{ alias }}/{{ alias }}.gene_expression.processed.tsv | Filtered and normalized gene x cell expression matrix. | per-sample |
| Transcript expression counts | ./{{ alias }}/{{ alias }}.transcript_expression.counts.tsv | Transcript x cell expression matrix. | per-sample |
| Processed transcript expression counts | ./{{ alias }}/{{ alias }}.transcript_expression.processed.tsv | Filtered and normalized transcript x cell expression matrix. | per-sample |
| Mitochondrial expression levels | ./{{ alias }}/{{ alias }}.gene_expression.mito.tsv | Per cell mitochondrial gene expression as percentage total of total gene expression. | per-sample |
| Knee plot | ./{{ alias }}/{{ alias }}.kneeplot.png | Knee plot illustrating the filtering of cells by read count. | per-sample |
| Saturation curves | ./{{ alias }}/{{ alias }}.saturation_curves.png | Saturation plots that indicate sampling of library complexity. | per-sample |
| Read tags | ./{{ alias }}/{{ alias }}.read_tags.tsv | Per read assigned barcodes UMIs genes and transcripts. | per-sample |
| Barcode counts | ./{{ alias }}/{{ alias }}.uncorrected_bc_counts.tsv | The counts of each barcode present in the sequenced library (only barcodes that have a 100% match in the 10x whitelist are included). | per-sample |
| Whitelist | ./{{ alias }}/{{ alias }}.whitelist.tsv | The barcodes found in the library that remain after filtering. | per-sample |
| Alignment output per chromosome | ./{{ alias }}/bams/{{ alias }}.{{ chromosome }}.tagged.bam | Genomic alignment output file per chromosome. | per-sample |
| Alignment index per chromosome | ./{{ alias }}/bams/{{ alias }}.{{ chromosome }}.tagged.bam.bai | Genomic alignment index file per chromosome. | per-sample |
| Alignment output per sample | ./{{ alias }}/bams/{{ alias }}.tagged.sorted.bam | Genomic alignment output file with aggregated chromosomes (when using --merge_bam). | per-sample |
| Alignment index per sample | ./{{ alias }}/bams/{{ alias }}.tagged.sorted.bam.bai | Genomic alignment index file with aggregated chromosomes (when using --merge_bam). | per-sample |


## Module list

### Concatenates input files and generate per read stats.

The [fastcat/bamstats](https://github.com/epi2me-labs/fastcat) tool is used to concatenate multi-file samples to be processed by the workflow. It will also output per read stats including average read lengths and qualities.

1. fastcat
2. parse_kit_metadata
3. getVersions                                  
4. getParams                                   
5. chunkReads                               

### Stranding and identification of full-length reads

This stage of the workflow assigns an adapter configuration to each read. 
This assigned configurations allows the stranding and orientating the reads. 

Adapter are located within the reads using [vsearch](https://github.com/torognes/vsearch) (`Read1` and `TSO` in Fig.1 in the case of the 3prime kit).

The following table details the various configurations and the actions taken for each.

| configuration   | action                                                    |
|-----------------|-----------------------------------------------------------|
| Full length     | Reads are trimmed from each side and oriented             |
| Single adapter1 | Reads are oriented and trimmed from adapter1 end only     |
| Single adapter2 | Reads are oriented and trimmed from the adapter2 end only |
| double adapter1 | Reads are trimmed from both sides                         |
| double adapter2 | Reads are trimmed from both sides                         |
| other           | No valid adapters found; not used in further analysis     | 

Adapter configuration summaries can be found in the output file  `{{ alias }}/{{ alias }}.config_stats.json"`

Concatenated reads are identified by adapter configuration and are split into individual subreads and 
reorientated if required.

6. stranding:call_adapter_scan   
7. stranding:combine_adapter_tables 
8. summarize_adapter_table         
9. stranding:extract_barcodes

### Aligning reads to genome
  Align the preprocessed reads to the reference genome. This enables gene and transcript read assignment in downstream steps.

10. align:call_paftools                         
11. align:get_chrom_sizes                      
12. align:build_minimap_index                    
13. align:align_to_ref (4)                       

### Extract cell barcodes and UMIs
 Extract 10x Genomics barcodes and UMI sequences from the stranded and trimmed reads

14. mergeTags                               

### Barcode correction
The aim of this stage is to correct errors present in the previously extracted barcodes.

The correction proceeds as follows:

* A shortlist of all high quality barcodes present in our sample is generated. 

This is done by adding an uncorrected barcode to the shortlist if it:

  * has a min quality > `barcode_min_quality` (default 15)

In each cell library there are expected to be some low quality cells and empty droplets that can be identified by their low number of reads.

To remove these cells, the shortlist is filtered with a quantile based threshold.

This threshold is determined by ranking the cells by read count and taking the top n cells (n = `expected_cells`).
The read count 95th percentile / 20 is the threshold used. This threshold can be visualised in the knee plots generated by the workflow.

For uncorrected barcodes not present in the shortlist, they are cross-referenced against the shortlist, and are assigned 
a barcode from this list if the candidate barcode meets the following criteria:

15. process_bams:split_gtf_by_chroms             
16. process_bams:get_contigs                 
17. process_bams:generate_whitelist
18. process_bams:assign_barcodes      
19. process_bams:combine_bams_and_tags 

### Gene and transcript assignment
Now that barcodes and UMIs have been assigned, the next stage is to assign a gene and transcript to each read. 

The first step is to create a transcriptome using stringtie2 (using long read mode `-L`).

The minimum required transcripts for a transcript to be called is 2. This can be changed, along with other stringtie settings using the 
`stringtie_opts` options (default "-c 2"). The resulting query transcriptome is then annotated with the supplied reference 
genome annotation using [gffcompare](https://ccb.jhu.edu/software/stringtie/gffcompare.shtml), annotating query transcripts with reference transcript and gene metadata.

The original reads are then mapped to this transcriptome, producing one or more alignments per read.

20. process_bams:stringtie (33)                  
21. process_bams:align_to_transcriptome (40)     

#### Transcript assignment
To assign a read to a transcript, we follow a similar procedure to that used by [FLAMES](https://github.com/LuyiTian/FLAMES).

* Transcripts that map to intronic query transcripts (those mapping to query transcripts with gffcompare classes ['i', 'y', 'p', 's'])
are set to unknown (-). This does not affect the gene assignment.

* Any read that uniquely maps to the annotated transcriptome is assigned that transcript.

* Any read that does not uniquely map to a transcript is processed with the following procedure:

  * Order alignments by alignment score (AS)

  * If the top alignment has a better AS or query coverage than the second, and
  has a minimum transcript coverage of 0.4, assign to this transcript, else set as unknown (-)

  * If the AS is the same between the 1st and 2nd alignment the choose the alignment that has the highest transcript coverage, if the coverage is > 0.8 

22. process_bams:assign_features (33)     

### UMI correction 
The next step is to correct UMI errors. The previous barcode correction step leveraged a
whitelist of all potential barcodes, drastically narrowing the search space. 

However, UMIs are random sequences and so there is no way of knowing beforehand
which UMIs will be in our library. To reduce the UMI search space, the reads are initially clustered by assigned gene, or if
no gene is assigned, by genomic interval. 

This also has the effect of reducing the likelihood of UMI collisions which occur due to the number
of total reads in a library usually being significantly higher than the total possible number of UMIS (16.7 million combinations for a 12bp UMI).

23. process_bams:cluster_umis 
24. process_bams:tag_bams (38)                  


25. combine_tag_files (1)           
26. process_bams:combine_final_tag_files (1)     
27. process_bams:umi_gene_saturation (1)         

### Make expression matrices
The gene x cell and transcript x cell expression matrices are the main outputs of the workflow and can be used in further analysis of 
the single cell experiment. 

28. process_bams:construct_expression_matrix 
29. process_bams:process_expression_matrix    
30. process_bams:pack_images       

### Tagging bam files
BAM files generated from aligning reads to the reference genome are now tagged with the 
following information from the workflow. By default, the BAMs are output per chromosome, but can be concatenated
into a single file per sampe using `merge_bam`. The new bam will contain the following tags:

  - CB: corrected cell barcode sequence

  - CR: uncorrected cell barcode sequence

  - CY: Phred quality scores of the uncorrected cell barcode sequence

  - UB: corrected UMI sequence

  - UR: uncorrected UMI sequence

  - UY: Phred quality scores of the uncorrected UMI sequence

31. process_bams:merge_transcriptome 
