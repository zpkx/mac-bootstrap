#!/usr/bin/env zsh
set -euo pipefail
SCRIPT_DIR="${0:A:h}"

# Powerlevel10k 的 gitstatus 需要控制终端，分配一次即可。
if [[ ! -t 0 ]]; then
  exec /usr/bin/script -q /dev/null "$SCRIPT_DIR/zsh-bench.sh" "$@"
fi
if (( $# > 1 )) || [[ ${1:-10} != <1-1000> ]]; then
  echo "Usage: ./zsh-bench.sh [1-1000]" >&2
  exit 2
fi

# 单个计时进程，首轮单列，不清空用户缓存。
exec /usr/bin/perl -MTime::HiRes=clock_gettime,CLOCK_MONOTONIC -e '
  my $runs = shift;
  my (@samples, $sum);
  for my $i (0 .. $runs) {
    my $start = clock_gettime(CLOCK_MONOTONIC);
    system("/bin/zsh", "-i", "-c", "exit 0") == 0 or die "zsh failed\n";
    my $ms = 1000 * (clock_gettime(CLOCK_MONOTONIC) - $start);
    if (!$i) {
      printf "Warm-up  %.2f ms\n", $ms;
      next;
    }
    push @samples, $ms;
    $sum += $ms;
  }
  @samples = sort { $a <=> $b } @samples;
  my $median = ($samples[int(($runs-1)/2)] + $samples[int($runs/2)]) / 2;
  printf "Runs     %d\nMin      %.2f ms\nMedian   %.2f ms\nMean     %.2f ms\nMax      %.2f ms\n",
    $runs, $samples[0], $median, $sum/$runs, $samples[-1];
' "${1:-10}"
