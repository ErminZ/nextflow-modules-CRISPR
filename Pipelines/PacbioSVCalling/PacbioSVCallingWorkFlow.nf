#!/usr/bin/env nextflow 
  
nextflow.enable.dsl=2

/*
 * Nextflow workflow for the Pacbio Long SV-calling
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

include { PBMM2_PACBIO } from '../../Modules/MappingModules.nf'
include { sniffles2 } from '../../Modules/NanoporeModules.nf'
include { pbsv } from '../../Modules/PacbioModules.nf'

workflow pacbio_SV {
  // required inputs
  take:
  bam_read
  minimap2_index_file
  minimap2_fasta_file
  pbsv_fasta_file

  // workflow implementation
  main:
  PBMM2_PACBIO(bam_read, minimap2_index_file, minimap2_fasta_file)
  pbsv(PBMM2_PACBIO.out.PBMM2_PACBIO_RAW_BAM, PBMM2_PACBIO.out.PBMM2_PACBIO_CLEANNED_BAM, pbsv_fasta_file,PBMM2_PACBIO.out.PBMM2_PACBIO_BAI)
  sniffles2(PBMM2_PACBIO.out.PBMM2_PACBIO_CLEANNED_BAM, minimap2_fasta_file, PBMM2_PACBIO.out.PBMM2_PACBIO_BAI)


}
