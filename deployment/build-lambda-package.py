import zipfile
import os
import shutil
import subprocess
import json

def build_lambda_package():
    """Build the Lambda deployment package"""
    print("Building Lambda package...")
    
    # Clean and create directory
    if os.path.exists('lambda-package'):
        shutil.rmtree('lambda-package')
    os.makedirs('lambda-package')
    
    # Check what files exist in src
    print("Checking source files...")
    src_dir = '../src'
    if os.path.exists(src_dir):
        files = os.listdir(src_dir)
        print(f"Files in src/: {files}")
        
        # Copy ALL Python files from src
        for file in files:
            if file.endswith('.py'):
                src_path = os.path.join(src_dir, file)
                shutil.copy(src_path, 'lambda-package/')
                print(f"✅ Copied {file}")
    else:
        print("❌ src directory not found")
    
    # Install dependencies
    print("Installing dependencies...")
    subprocess.run(['pip', 'install', 'aiohttp', '-t', 'lambda-package/'], check=True)
    subprocess.run(['pip', 'install', 'requests', '-t', 'lambda-package/'], check=True)
    
    # Create ZIP
    print("Creating ZIP package...")
    shutil.make_archive('lambda-package', 'zip', 'lambda-package')
    
    print("✅ Lambda package built successfully!")
    return 'lambda-package.zip'

def update_lambda():
    """Update the Lambda function with the new package"""
    print("Updating Lambda function...")
    
    # Build package
    zip_file = build_lambda_package()
    
    # Update Lambda function
    subprocess.run([
        'aws', 'lambda', 'update-function-code',
        '--function-name', 'playwright-proxy',
        '--zip-file', f'fileb://{zip_file}'
    ], check=True)
    
    print("✅ Lambda function updated successfully!")

if __name__ == "__main__":
    build_lambda_package()