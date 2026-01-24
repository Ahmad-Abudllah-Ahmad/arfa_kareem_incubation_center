# build_files.sh
echo "Building project..."
python3 -m pip install -r requirements.txt
echo "Collecting static files..."
python3 manage.py collectstatic --noinput
echo "Build finished!"
