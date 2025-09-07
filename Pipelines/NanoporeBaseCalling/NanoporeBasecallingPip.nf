/*
 * Nanopore Base-calling Pipeline
 *
 * Author: Ermin Zhao
 */
nextflow.enable.dsl=2

/*
 * Pipeline Input Parameters Section
 */
params.sample_id = 'BIOLOGICAL'
params.runid = '20230809_1255_MN43115_FAW10011_TEST'
params.outdir = "s3://vorbio-analysis.dev/ermin_test/"
params.pod5dir = 's3://vorbio-analysis.dev/ermin_test/20230809_1255_MN43115_FAW10011_TEST/POD5/'

/*
 * Pipeline Params Log Section
 */
log.info """\
         Nanopore Basecalling Dorado Pipeline
         ===================================
         sample_id              : ${params.sample_id}
         runid                 : ${params.runid}
         outdir                : ${params.outdir}
         pod5_directory        : ${params.pod5dir}
         """
         .stripIndent()

/*
 * Pipeline Log Header Section
 */
include { dorado_v7 } from './NanoporeBasecallingWorkFlow.nf'

workflow {
    dorado_v7(params.pod5dir, params.sample_id, params.runid)       
}
