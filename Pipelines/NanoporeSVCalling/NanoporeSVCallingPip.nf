/* 
 * NanoporeSV Pipeline 
 * Using Nextfloq DSL2
 * 
 * Author: Ermin Zhao and Ruijia Wang 
 */ 
nextflow.enable.dsl=2

/* 
 * Pipeline Input Parameters Section 
 */

params.amplicon = "chr14:22546938-22548522"
params.reads = "s3://vorbio-sequencing/nano/testSV/"
params.outdir = "s3://vorbio-analysis.dev/ruijiatest/testsv_1130/"
params.fastqPattern = "*_R1_001.fastq.gz"

/* 
 * Pipeline Params Log Section 
 */
log.info """\
         NanoporeSV Pipeline    
         ===================================
         reads                      : ${params.reads}
         fastqPattern               : ${params.fastqPattern}
         outdir                     : ${params.outdir}
         reference                  : ${params.minimap2_fasta_file}
         amplicon                   : ${params.amplicon}
         index                      : ${params.minimap2_index_file}
         """
         .stripIndent()


/* 
 * Pipeline Log Header Section 
 */
include { nanopore_SV } from './NanoporeSVCallingWorkFlow.nf'

workflow {
    nanopore_SV(
    Channel.fromPath(params.reads+params.fastqPattern, checkIfExists:false).filter { !it.name.contains('Undetermined')}
    .map { file ->
        tuple(file.name.toString().replace('_R1_001.fastq.gz',''),file)}.view(),
    params.minimap2_index_file, params.minimap2_fasta_file,params.amplicon
    )                         
}

/* 
 * Pipeline Running Log Section
 */
workflow.onComplete {
println "##Pipeline execution summary##"
println "---------------------------"
println "##Pipeline version: $params.ModuleVersion"
println "##Completed at: $workflow.complete"
println "##Duration: ${workflow.duration}"
println "##Success: ${workflow.success ? 'OK' : 'failed' }"
println "##Exit status: ${workflow.exitStatus}"

}
