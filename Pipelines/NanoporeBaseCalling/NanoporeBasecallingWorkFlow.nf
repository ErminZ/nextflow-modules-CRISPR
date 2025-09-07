#!/usr/bin/env nextflow 
  
nextflow.enable.dsl=2

/*
 * Nextflow workflow for Nanopore Base-calling v2
 *
 * Author: Ermin Zhao <ezhao@vorbio.com>
 * Institution: Vor Biopharma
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

include { dorado;samtoolsFASTQ } from '../../Modules/NanoporeModules.nf'

/* 
 * define the data analysis workflow 
 */

workflow dorado_v7 {
     // required inputs
    take:
      pod5_directory
      sample_id
      runid

    // workflow implementation
    main:
      dorado(pod5_directory,sample_id,runid)
      samtoolsFASTQ(dorado.out.dorado_NANOPORE_RAW_BAM, runid)
}
