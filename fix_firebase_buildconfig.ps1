# Script para agregar buildConfig true a todos los paquetes de Firebase
$pubCache = "C:\Users\Josue Acosta\AppData\Local\Pub\Cache\hosted\pub.dev"
$packages = @(
    "firebase_auth-4.10.1",
    "firebase_core-2.17.0", 
    "firebase_storage-11.2.8"
)

foreach ($package in $packages) {
    $buildGradlePath = "$pubCache\$package\android\build.gradle"
    
    if (Test-Path $buildGradlePath) {
        Write-Host "Procesando: $package"
        
        # Leer el archivo
        $content = Get-Content $buildGradlePath -Raw
        
        # Verificar si ya tiene buildFeatures
        if ($content -notmatch "buildFeatures\s*\{") {
            # Buscar la línea android { y agregar buildFeatures después
            $pattern = "(android\s*\{[^}]*?)(compileSdkVersion\s+\d+)"
            $replacement = "`$1`n  buildFeatures {`n    buildConfig true`n  }`n  `$2"
            
            $newContent = $content -replace $pattern, $replacement
            
            # Escribir el archivo modificado
            Set-Content $buildGradlePath -Value $newContent -NoNewline
            Write-Host "  ✓ buildConfig agregado a $package"
        } else {
            Write-Host "  - $package ya tiene buildFeatures configurado"
        }
    } else {
        Write-Host "  ✗ No se encontró: $buildGradlePath"
    }
}

Write-Host "`nProceso completado!"
