#!/usr/bin/env nextflow 
  
nextflow.enable.dsl=2

/*
 * Nextflow workflow for known SV quantification
 *
 * Author: Ermin Zhao <ezhao@vorbio.com>
 * Institution: Vor Biopharma
 *
 */

/*
 * include requires Modules
 */
include {fastcat;blastn;clair3 } from '../../Modules/NanoporeModules.nf'
include { MINIMAP2_NANOPORE } from '../../Modules/MappingModules.nf'
/*
 * define data analysis workflow
 */
workflow blastn_sv {
    // inputs
    take:
        readFiles
        blastdb
        minimap2_index_file
	minimap2_fasta_file
        amplicon
    // workflow
    main:
        fastcat(readFiles)
	blastn(fastcat.out.fastcat_NANOPORE_TRIM_FASTQ, blastdb)
        MINIMAP2_NANOPORE(blastn.out.blastn_NANOPORE_minimap2_FASTQ, minimap2_index_file, minimap2_fasta_file, amplicon) 
        clair3(MINIMAP2_NANOPORE.out.MINIMAP2_NANOPORE_CLEANNED_BAM, minimap2_fasta_file, minimap2_index_file, MINIMAP2_NANOPORE.out.MINIMAP2_NANOPORE_BAI)
}
