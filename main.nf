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
    .fromFilePairs(params.reads, flat: true)
    .filter { sample, r1, r2 -> sampleIds == null || sample in sampleIds }
    .toSortedList { a, b ->
      // Preserve sample_list file order when given, else fall back to alphabetical
      sampleIds != null ? sampleIds.indexOf(a[0]) <=> sampleIds.indexOf(b[0]) : a[0] <=> b[0]
    }
    .flatMap { pairs ->
      def total = pairs.size()
      def start = params.batch_start > 0 ? params.batch_start - 1 : 0
      def end   = params.batch_end   > 0 ? Math.min(params.batch_end, total) : total
      if (start >= end) {
        log.warn "Batch range [${params.batch_start}-${params.batch_end}] selects no samples out of ${total} available."
        return []
      }
      log.info "Processing samples ${start + 1}-${end} of ${total} (batch_start=${params.batch_start}, batch_end=${params.batch_end})"
      return pairs[start..<end]
    }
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
    def report      = file("${projectDir}/broken_samples.txt")
    def traceFile   = file("${projectDir}/${params.outdir}_trace.txt")
    def lines       = []
    def failedList  = []
    lines << "=== Run (${params.outdir}) -- ${workflow.complete} ==="

    // Process failures from trace (e.g. corrupted files in TRIM_ADAPTOR)
    if (traceFile.exists()) {
        traceFile.eachLine { line, i ->
            if (i == 1) return
            def cols = line.split('\t')
            if (cols.size() > 4 && cols[4] == 'FAILED') {
                def name    = cols[3]
                def process = name.replaceAll(/\s*\(.*\)/, '').trim()
                def sample  = name.replaceAll(/.*\((.+)\).*/, '$1').trim()
                failedList << "  [FAILED]  Sample: ${sample}  |  Process: ${process}  |  Reason: corrupted or missing file"
            }
        }
    }

    if (failedList) {
        lines << "FAILED SAMPLES (${failedList.size()}):"
        lines.addAll(failedList)
    } else {
        lines << "All samples completed successfully."
    }
    lines << ""

    report.append(lines.join('\n') + '\n')
    log.info "Broken-sample report updated: ${report}"

    if (params.clean_work) {
        if (workflow.success && failedList.isEmpty()) {
            def workDir = file("${projectDir}/work")
            log.info "clean_work: deleting ${workDir}"
            workDir.deleteDir()
        } else {
            log.warn "clean_work: skipped -- run had failures, work/ left in place for debugging"
        }
    }
    
}
