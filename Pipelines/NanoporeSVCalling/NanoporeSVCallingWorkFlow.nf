#!/usr/bin/env nextflow 
  
nextflow.enable.dsl=2

/*
 * Nextflow workflow for the Nanopore Long SV-calling
 *
 * Author: Ermin Zhao <ezhao@vorbio.com>; Ruijia Wang <rwang@vorbio.com>;
 * Institution: Vor Biopharma
 * Department: Computational Biology
 *
 */

/*
 * Developed on:
 *
 * N E X T F L O W
 *
 */

/*
 * Import required Modules
 */

include { MINIMAP2_NANOPORE } from '../../Modules/MappingModules.nf'
include { sniffles2 } from '../../Modules/NanoporeModules.nf'

workflow nanopore_SV {
  // required inputs
  take:
  fastq
  minimap2_index_file
  minimap2_fasta_file
  amplicon
  // workflow implementation
  main:
  MINIMAP2_NANOPORE(fastq, minimap2_index_file, minimap2_fasta_file,amplicon)
  sniffles2(MINIMAP2_NANOPORE.out.MINIMAP2_NANOPORE_CLEANNED_BAM, minimap2_fasta_file, MINIMAP2_NANOPORE.out.MINIMAP2_NANOPORE_BAI)


}
