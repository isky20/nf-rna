#!/usr/bin/env nextflow
nextflow.enable.dsl=2

workflow {

  def sampleIds = null
  if (params.sample_list) {
    sampleIds = file(params.sample_list)
                  .readLines()
                  .drop(1)          // skip header "samplesid" //test
                  *.trim()
                  .findAll { it }
  }

  
  Channel
    .fromFilePairs(params.reads, flat: true)             // [sample, R1, R2]
    .filter { sample, r1, r2 -> sample in sampleIds }    // keep samples in the list
    .set { read_pairs }

  index_dir_ch = Channel.value(file(params.star_index))
  gtf_ch       = Channel.value(file(params.gtf))

  trimfq = TRIM_ADAPTOR(read_pairs)
  bams   = ALIGN_STAR(trimfq, index_dir_ch, gtf_ch)
  FEATURECOUNT(bams.bam.map { it[1] }.collect(), gtf_ch)

}


include { TRIM_ADAPTOR } from '/home/projectadmin/isky20/01.projects/14.ultravitromics_18_6/star/00.code/01.trim.nf'
include { ALIGN_STAR }   from '/home/projectadmin/isky20/01.projects/14.ultravitromics_18_6/star/00.code/04.align_star.nf'
include { FEATURECOUNT } from '/home/projectadmin/isky20/01.projects/14.ultravitromics_18_6/star/00.code/05.featurecount.nf'




workflow.onComplete {
    // the trace file is a table of all tasks
    def trace = file("${params.outdir}_trace.txt")

    // get the names of failed tasks, e.g. "TRIM_ADAPTOR (CA15)"
    def failed = trace.readLines()
                      .drop(1)                          // skip the header
                      .collect { it.split('\t') }       // split each row into columns
                      .findAll { it[4] == 'FAILED' }    // column 4 = status
                      .collect { it[3] }                // column 3 = name

    // add the result to the report
    def report = file("${projectDir}/broken_samples.txt")
    report.append("=== ${params.outdir} -- ${workflow.complete} ===\n")
    report.append(failed ? failed.join('\n') + '\n' : "No failed tasks.\n")
}
