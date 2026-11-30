import React, { useState, useRef, useEffect } from 'react';
import {
  Camera,
  Upload,
  Trash2,
  AlertCircle,
  Loader2,
  X,
  ScanLine,
  RefreshCw,
  Sparkles,
  Check,
  Lock,
} from 'lucide-react';
import { compressImage, validateImageFile, CompressedImage, MAX_IMAGES } from '../../utils/imageCompressor';
import { useTranslation } from 'react-i18next';

interface ImageUploaderProps {
  images: CompressedImage[];
  onImagesChange: (images: CompressedImage[]) => void;
  disabled?: boolean;
  onAnalyze?: (image: CompressedImage) => void;
  analyzing?: boolean;
}

type CameraStatus = 'idle' | 'requesting' | 'live' | 'denied' | 'unavailable';

export const ImageUploader: React.FC<ImageUploaderProps> = ({
  images,
  onImagesChange,
  disabled = false,
  onAnalyze,
  analyzing = false,
}) => {
  const { t } = useTranslation();
  const [compressing, setCompressing] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [dragActive, setDragActive] = useState(false);
  const [cameraStatus, setCameraStatus] = useState<CameraStatus>('idle');
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [lastCaptured, setLastCaptured] = useState<CompressedImage | null>(null);

  const galleryInputRef = useRef<HTMLInputElement>(null);
  const videoRef = useRef<HTMLVideoElement>(null);
  const streamRef = useRef<MediaStream | null>(null);

  const stopCamera = () => {
    streamRef.current?.getTracks().forEach((track) => track.stop());
    streamRef.current = null;
    setCameraStatus('idle');
    setLastCaptured(null);
  };

  const startCamera = async () => {
    if (disabled || images.length >= MAX_IMAGES) return;
    setCameraError(null);
    try {
      if (!navigator.mediaDevices?.getUserMedia) {
        setCameraStatus('unavailable');
        return;
      }
      setCameraStatus('requesting');
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: { ideal: 'environment' } },
        audio: false,
      });
      streamRef.current = stream;
      setCameraStatus('live');
      requestAnimationFrame(() => {
        if (videoRef.current) {
          videoRef.current.srcObject = stream;
          void videoRef.current.play();
        }
      });
    } catch {
      setCameraStatus('denied');
    }
  };

  // Camera-first: attempt to open the live viewfinder as soon as the screen mounts.
  useEffect(() => {
    if (!disabled && images.length === 0) {
      setCameraStatus('requesting');
      void startCamera();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Stop the camera when the component unmounts.
  useEffect(() => {
    return () => stopCamera();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleFiles = async (fileList: FileList | null, opts?: { fromCapture?: boolean }) => {
    if (!fileList || fileList.length === 0) return;
    setErrorMessage(null);

    const availableSlots = MAX_IMAGES - images.length;
    if (availableSlots <= 0) {
      setErrorMessage(`Maximum ${MAX_IMAGES} images permitted.`);
      return;
    }

    const filesToProcess = Array.from(fileList).slice(0, availableSlots);
    setCompressing(true);

    try {
      const newlyCompressed: CompressedImage[] = [];

      for (const file of filesToProcess) {
        const validation = validateImageFile(file);
        if (!validation.valid) {
          setErrorMessage(validation.error || 'Invalid file');
          continue;
        }

        const compressed = await compressImage(file);
        newlyCompressed.push(compressed);
      }

      if (newlyCompressed.length > 0) {
        const updated = [...images, ...newlyCompressed];
        onImagesChange(updated);
        if (opts?.fromCapture && newlyCompressed.length === 1) {
          setLastCaptured(newlyCompressed[0]);
        }
      }
    } catch (err: any) {
      setErrorMessage(err.message || 'Error processing image');
    } finally {
      setCompressing(false);
      if (galleryInputRef.current) galleryInputRef.current.value = '';
    }
  };

  const capturePhoto = async () => {
    const video = videoRef.current;
    if (!video || video.videoWidth === 0 || disabled || compressing || images.length >= MAX_IMAGES) return;
    const canvas = document.createElement('canvas');
    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight;
    canvas.getContext('2d')?.drawImage(video, 0, 0, canvas.width, canvas.height);
    const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.92));
    if (!blob) return;
    const file = new File([blob], `camera-${Date.now()}.jpg`, { type: 'image/jpeg' });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    await handleFiles(transfer.files, { fromCapture: true });
  };

  const retakeLatest = () => {
    if (lastCaptured && images.length > 0) {
      onImagesChange(images.filter((img) => img.dataUrl !== lastCaptured.dataUrl));
      setLastCaptured(null);
    } else {
      setLastCaptured(null);
    }
    setCameraError(null);
  };

  const handleRemove = (index: number) => {
    const updated = images.filter((_, i) => i !== index);
    onImagesChange(updated);
    if (lastCaptured && images[index]?.dataUrl === lastCaptured.dataUrl) {
      setLastCaptured(null);
    }
  };

  const handleDrag = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (e.type === 'dragenter' || e.type === 'dragover') {
      setDragActive(true);
    } else if (e.type === 'dragleave') {
      setDragActive(false);
    }
  };

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setDragActive(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      handleFiles(e.dataTransfer.files);
    }
  };

  const shutterStyle: React.CSSProperties = {
    width: 72,
    height: 72,
    borderRadius: '50%',
    border: '5px solid rgba(16, 185, 129, 0.85)',
    background: 'rgba(16, 185, 129, 0.12)',
    cursor: 'pointer',
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'center',
    transition: 'all 0.15s',
  };

  return (
    <div className="image-gallery space-y-4">
      {/* Hidden file inputs */}
      <input
        ref={galleryInputRef}
        type="file"
        accept="image/jpeg,image/png,image/webp"
        multiple
        className="hidden"
        disabled={disabled || images.length >= MAX_IMAGES || compressing}
        onChange={(e) => handleFiles(e.target.files)}
      />

      {/* ------------------------------------------------------------- */}
      {/* LIVE CAMERA (primary interaction)                             */}
      {/* ------------------------------------------------------------- */}
      {(cameraStatus === 'live' || cameraStatus === 'requesting') && !lastCaptured && (
        <div className="camera-stage rounded-3xl border border-slate-700 bg-slate-950 overflow-hidden shadow-xl">
          {cameraStatus === 'requesting' ? (
            <div className="flex flex-col items-center justify-center gap-3 px-6" style={{ minHeight: 280 }}>
              <Loader2 className="w-9 h-9 animate-spin text-emerald-400" />
              <p className="text-sm text-slate-300">{t('lot.cameraRequesting')}</p>
            </div>
          ) : (
            <>
              <div className="relative" style={{ aspectRatio: '4 / 3' }}>
                <video ref={videoRef} playsInline muted className="h-full w-full object-cover" />

                {/* camera guiding frame */}
                <div
                  style={{
                    position: 'absolute',
                    inset: '10%',
                    border: '2px dashed rgba(255,255,255,0.45)',
                    borderRadius: 18,
                    pointerEvents: 'none',
                  }}
                />
                <span
                  style={{
                    position: 'absolute',
                    top: 12,
                    left: 12,
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: 6,
                    padding: '5px 11px',
                    borderRadius: 999,
                    background: 'rgba(2, 6, 23, 0.65)',
                    color: '#a7f3d0',
                    fontSize: '0.72rem',
                    fontWeight: 700,
                    letterSpacing: 0.3,
                  }}
                >
                  <span className="inline-block w-2 h-2 rounded-full" style={{ background: '#34d399', boxShadow: '0 0 8px #34d399' }} />
                  {t('lot.cameraLive')}
                </span>
                <button
                  type="button"
                  onClick={stopCamera}
                  aria-label="Close camera"
                  className="absolute top-2 right-2 rounded-lg p-2 text-slate-200 hover:bg-slate-800/80 focus:outline-none"
                >
                  <X className="h-5 w-5" />
                </button>
              </div>

              <div className="flex flex-col items-center gap-3 px-4 pb-5 pt-4">
                <p className="text-center text-xs text-slate-400">{t('lot.cameraInstructions')}</p>
                <button
                  type="button"
                  onClick={capturePhoto}
                  disabled={disabled || compressing || images.length >= MAX_IMAGES}
                  aria-label="Capture photo"
                  className="rounded-full focus:outline-none focus-visible:ring-4 focus-visible:ring-emerald-400/40 disabled:opacity-40"
                  style={shutterStyle}
                >
                  <Camera className="w-8 h-8 text-emerald-500" />
                </button>
                <p className="text-[11px] text-slate-500">
                  {images.length}/{MAX_IMAGES} {t('lot.capturedPhoto')}
                </p>
              </div>
            </>
          )}
        </div>
      )}

      {/* Camera denied / unavailable fallback */}
      {(cameraStatus === 'denied' || cameraStatus === 'unavailable') && (
        <div
          className="rounded-3xl border border-amber-300/40 bg-amber-950/30 px-5 py-6 text-center"
          style={{ minHeight: 220 }}
        >
          <AlertCircle className="w-9 h-9 text-amber-300 mx-auto mb-3" />
          <p className="font-bold text-amber-100 text-sm">{t('lot.cameraDeniedTitle')}</p>
          <p className="text-xs text-amber-200/80 mt-1 mb-4 max-w-sm mx-auto">{t('lot.cameraDeniedBody')}</p>
          <div className="flex flex-wrap items-center justify-center gap-3">
            <button
              type="button"
              onClick={() => galleryInputRef.current?.click()}
              disabled={disabled || compressing}
              className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white text-sm font-semibold shadow-md transition disabled:opacity-50"
            >
              <Upload className="w-4 h-4" />
              {t('lot.uploadGallery')}
            </button>
            <button
              type="button"
              onClick={() => void startCamera()}
              disabled={cameraStatus === 'unavailable'}
              className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-200 text-sm font-semibold border border-slate-600 transition disabled:opacity-40"
            >
              <RefreshCw className="w-4 h-4" />
              {t('lot.retake')}
            </button>
          </div>
        </div>
      )}

      {/* Captured photo preview with Retake / Analyze actions */}
      {lastCaptured && cameraStatus !== 'unavailable' && (
        <div className="rounded-3xl border border-emerald-600/40 bg-slate-900 overflow-hidden">
          <div className="flex items-center justify-between px-4 py-3 border-b border-slate-800">
            <span className="inline-flex items-center gap-2 text-xs font-bold text-emerald-300">
              <ScanLine className="w-4 h-4 text-emerald-400" /> {t('lot.capturedPhoto')}
            </span>
            <span className="inline-flex items-center gap-1.5 text-[11px] text-slate-400">
              <Lock className="w-3 h-3" /> {t('lot.stepPhotos')}
            </span>
          </div>
          <div className="p-3">
            <img
              src={lastCaptured.dataUrl}
              alt="Captured preview"
              className="w-full rounded-2xl object-cover"
              style={{ aspectRatio: '4 / 3', maxHeight: 420 }}
            />
          </div>
          <div className="flex items-center justify-center gap-3 pb-4 px-4">
            <button
              type="button"
              onClick={retakeLatest}
              className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-200 text-sm font-semibold border border-slate-700 transition"
            >
              <RefreshCw className="w-4 h-4" />
              {t('lot.retake')}
            </button>
            <button
              type="button"
              onClick={() => {
                if (onAnalyze) {
                  onAnalyze(lastCaptured);
                }
                setLastCaptured(null);
              }}
              disabled={analyzing}
              className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white text-sm font-bold shadow-lg transition disabled:opacity-60"
            >
              {analyzing ? <Loader2 className="w-4 h-4 animate-spin" /> : <Sparkles className="w-4 h-4" />}
              {analyzing ? t('lot.aiAnalyzing') : t('lot.analyzeNow')}
            </button>
            <button
              type="button"
              onClick={() => setLastCaptured(null)}
              className="px-3.5 py-2.5 rounded-xl text-slate-400 hover:text-white text-sm font-semibold transition"
            >
              {t('lot.donePreview')}
            </button>
          </div>
        </div>
      )}

      {/* Upload as secondary option */}
      {images.length < MAX_IMAGES && cameraStatus !== 'live' && !lastCaptured && (
        <div
          className={`upload-dropzone border-2 border-dashed rounded-xl p-6 text-center transition-all ${
            dragActive
              ? 'border-emerald-500 bg-emerald-50/10'
              : 'border-slate-700 hover:border-slate-500 bg-slate-900/60'
          }`}
          onDragEnter={handleDrag}
          onDragLeave={handleDrag}
          onDragOver={handleDrag}
          onDrop={handleDrop}
        >
          <div className="flex flex-col items-center justify-center space-y-3">
            <div className="flex items-center gap-3">
              <button
                type="button"
                onClick={() => galleryInputRef.current?.click()}
                disabled={disabled || compressing}
                className="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-200 text-sm font-semibold border border-slate-600 transition disabled:opacity-50"
              >
                <Upload className="w-4 h-4" />
                {t('lot.uploadGallery')}
              </button>
            </div>

            <p className="text-xs text-slate-400">
              {t('lot.dragDrop')} &bull; {images.length}/{MAX_IMAGES} {t('lot.capturedPhoto').toLowerCase()}
            </p>
            <p className="text-[11px] text-slate-500">{t('lot.maxPhotosNotice')}</p>
          </div>
        </div>
      )}

      {/* Camera / permission error */}
      {cameraError && (
        <div className="mt-3 flex items-center gap-2 rounded-xl border border-amber-200 bg-amber-50 p-3 text-sm text-amber-800">
          <AlertCircle className="h-4 w-4 shrink-0" />
          {cameraError}
        </div>
      )}

      {/* Loading state */}
      {compressing && (
        <div className="flex items-center justify-center gap-2 p-3 rounded-lg bg-slate-800 text-emerald-400 text-sm">
          <Loader2 className="w-4 h-4 animate-spin" />
          <span>Compressing &amp; preparing images locally...</span>
        </div>
      )}

      {/* Error display */}
      {errorMessage && (
        <div className="flex items-center gap-2 p-3 rounded-lg bg-rose-950/60 border border-rose-800 text-rose-300 text-sm">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{errorMessage}</span>
        </div>
      )}

      {/* Image Preview Grid */}
      {images.length > 0 && (
        <div className="photo-grid grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-3">
          {images.map((img, index) => (
            <div
              key={index}
              className="photo-tile relative group rounded-xl overflow-hidden border border-slate-700 bg-slate-800 shadow-md aspect-square"
            >
              <img src={img.dataUrl} alt={img.originalName} className="photo-preview w-full h-full object-cover" />

              {index === 0 && (
                <div className="primary-badge absolute top-2 left-2 px-1.5 py-0.5 rounded bg-emerald-600 text-[10px] font-bold text-white shadow">
                  ★ Primary
                </div>
              )}

              <div className="photo-meta absolute bottom-2 left-2 px-1.5 py-0.5 rounded bg-slate-950/80 text-[10px] text-slate-300 backdrop-blur-sm">
                Photo {index + 1} &middot; {(img.fileSize / 1024).toFixed(0)} KB
              </div>

              {!disabled && (
                <button
                  type="button"
                  onClick={() => handleRemove(index)}
                  className="photo-delete absolute top-2 right-2 p-1.5 rounded-lg bg-rose-900/80 hover:bg-rose-700 text-white transition opacity-90 group-hover:opacity-100 shadow"
                  title="Remove photo"
                >
                  <Trash2 className="w-3.5 h-3.5" />
                </button>
              )}

              {onAnalyze && images[index] === lastCaptured && (
                <div className="absolute inset-x-2 bottom-2 flex items-center justify-center rounded-lg bg-emerald-600/90 py-1 text-[10px] font-bold text-white">
                  <Check className="w-3 h-3 mr-1" /> {t('lot.analyzeNow')}
                </div>
              )}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};