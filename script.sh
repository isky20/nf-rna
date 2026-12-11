# ------------------------- config -------------------------
SAMPLE_LIST="/home/projectadmin/isky20/01.projects/phi/00.code/samplesid.txt"
FIRST_BATCH=1
LAST_BATCH=$(grep -c . "$SAMPLE_LIST")
BATCH_SIZE=10
SUFFIX="mikrogen_phi"            # results_batch<start>_<end>_<SUFFIX>
BROKEN_LOG="broken_${SUFFIX}.txt"
: > "$BROKEN_LOG"

# ----------------------------------------------------------
 
for (( start=FIRST_BATCH; start<=LAST_BATCH; start+=BATCH_SIZE )); do
 
    end=$(( start + BATCH_SIZE - 1 ))
    (( end > LAST_BATCH )) && end=$LAST_BATCH
 
    outdir="results_batch${start}_${end}_${SUFFIX}"
    trace="${outdir}_trace.txt"
 
    echo "==================================================================="
    echo ">>> [$(date '+%F %T')] batch ${start}-${end}  ->  ${outdir}"
    echo "==================================================================="
 
    workdir="work_${outdir}"     # separate work dir per batch

    rm -f "$trace"                # so an old trace is never read by mistake

    status=0
    nextflow run main.nf \
        -work-dir "$workdir" \
        --sample_list "$SAMPLE_LIST" \
        --batch_start "$start" \
        --batch_end   "$end" \
        --outdir      "$outdir" || status=$?

    # trace columns: 4 = "PROCESS (sample)", 5 = status
    broken=""
    if [[ -f $trace ]]; then
        broken=$(awk -F'\t' '$5=="FAILED" && $4 ~ /^(TRIM_ADAPTOR|ALIGN_STAR) /' "$trace" | cut -f4)
        mv "$trace" "$outdir/" 2>/dev/null || { mkdir -p "$outdir" && mv "$trace" "$outdir/"; }
    fi

    if (( status == 0 )); then
        rm -rf "$workdir"
    elif [[ -n $broken ]] && (( status != 130 && status != 143 )) \
         && ! grep -q $'\tFEATURECOUNT\t' <(awk -F'\t' '$5=="FAILED"' "$outdir/$trace"); then
        # only some samples are broken: report them and carry on
        echo "!!! broken samples in batch ${start}-${end} (work kept in $workdir):"
        echo "$broken" | sed 's/^/      /'
        echo "$broken" | sed "s/^/batch ${start}-${end}: /" >> "$BROKEN_LOG"
    else
        echo "!!! nextflow failed (exit $status) in batch ${start}-${end}; kept $workdir" >&2
        exit 1
    fi

    echo ">>> batch ${start}-${end} done at $(date '+%F %T')"
    echo
done
 
echo "### All batches ${FIRST_BATCH}-${LAST_BATCH} finished."
if [[ -s $BROKEN_LOG ]]; then
    echo "### Broken samples (also in $BROKEN_LOG):"
    cat "$BROKEN_LOG"
else
    echo "### No broken samples."
fi
