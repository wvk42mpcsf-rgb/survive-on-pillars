cd /home/user/tab/work/items
L=/home/user/tab/work/rbx/lune; I=/home/user/tab/work/rbx/laneC2/inst
rm -rf $I/src_inst; timeout 170 $L run /home/user/tab/tasks/05d273b9-aa8e-45aa-bfd2-0e35764ac83b/w/dump213.luau $I/scratch-v236-itemsv2.rbxl $I/src_inst > $I/dump.out 2>&1
timeout 170 $L run /home/user/tab/tasks/a81bdc3a-2846-4e7e-87c9-25667195a206/w/harness_v207_rise.luau $I/scratch-v236-itemsv2.rbxl $I/rise.csv > $I/rise.out 2>&1
echo "rise_cmp $(cmp -s $I/rise.csv /home/user/tab/tasks/e95a9800-fab6-4ee7-bac9-7c6c7cf35180/w/rise_v218.csv && echo SAME || echo DIFF)" > $I/rise_cmp.txt
timeout 120 $L run /home/user/tab/tasks/8329b87c-7818-4299-86f6-0e453aaac159/w/harness_v229_kill.luau $I/scratch-v236-itemsv2.rbxl > $I/kill.out 2>&1
bash /home/user/tab/tasks/760952f0-e8c4-491d-96b2-002458e85a35/w/runh.sh $I/scratch-v236-itemsv2.rbxl $I/src_inst/ $I/h > $I/runh.out 2>&1
echo ALLDONE > $I/alldone
