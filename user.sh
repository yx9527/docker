img=ubuntu
tag=latest
if [ $1 ]; then
    if [ $2 ]; then img=$1; shift; fi
    tag=$1; shift
fi
docker images
i=`docker images|awk "/^$(echo $img|sed 's/\//\\\\\//g')\s+$tag\s+/"`
j=`docker images|awk "/^yangxu\/$(echo $img|sed 's/\//\\\\\//g')\s+$tag\s+/"`
if [ "$i" ]; then
    [ ! "$j" ] || echo "yangxu/$img:$tag exists"
    cmd="docker tag $img:$tag yangxu/$img:$tag && docker rmi $img:$tag" && echo $cmd && eval $cmd
else
    echo "$img:$tag not found"
    [ "$j" ] && echo "yangxu/$img:$tag exists" || exit
fi
cat > Dockerfile << EOF
FROM yangxu/$img:$tag
RUN sed -i "s/^\(`id -un`\):\(\w\+\):\(\w\+\):\(\w\+\):/\1:\2:`id -u`:`id -g`:/" /etc/passwd || \\
    echo "`id -un`:x:`id -u`:`id -g`::/home/`id -un`:/bin/bash" >> /etc/passwd && \\
    sed -i "s/^\(`id -gn`\):\(\w\+\):\(\w\+\):/\1:\2:`id -g`:/" /etc/group || \\
    echo "`id -gn`:x:`id -g`:" >> /etc/group
EOF
docker build . -t $img:$tag
for i in `docker images|awk '/<none>/{print $3}'`; do docker rmi $i; done
docker images
