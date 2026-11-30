import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  VernacularLanguage,
  ScrapCategoryKey,
  ActiveScreenKey,
  CommodityPrice,
} from './VernacularTypes';
import { VERNACULAR_TRANSLATIONS } from './vernacularTranslations';
import { ScreenHome } from './ScreenHome';
import { ScreenCameraReal } from './ScreenCameraReal';
import { ScreenPriceBoard } from './ScreenPriceBoard';
import { ScreenRecyclerMatch } from './ScreenRecyclerMatch';
import { ScreenHandoverReceipt } from './ScreenHandoverReceipt';
import { ScreenEarnings } from './ScreenEarnings';
import { ScreenIVRHelpline } from './ScreenIVRHelpline';
import { ScreenSafetyAdvice } from './ScreenSafetyAdvice';
import { playAudioBeep } from './speechAndAudio';
import { useAuthStore } from '../../../store/authStore';
import i18n from '../../../i18n/i18n';
import {
  Home,
  Scan,
  TrendingUp,
  Briefcase,
  MoreHorizontal,
  FileCheck,
  Wallet,
  Phone,
  ShieldAlert,
  User,
  Wifi,
  WifiOff,
  Leaf,
  X,
  ArrowLeft,
} from 'lucide-react';

interface CollectorVernacularDashboardViewProps {
  initialLanguage?: VernacularLanguage;
}

export const CollectorVernacularDashboardView: React.FC<CollectorVernacularDashboardViewProps> = ({
  initialLanguage = 'hi',
}) => {
  const setGlobalLanguage = useAuthStore((state) => state.setLanguage);
  const { user } = useAuthStore();
  const [language, setLanguage] = useState<VernacularLanguage>(initialLanguage);
  const [activeScreen, setActiveScreen] = useState<ActiveScreenKey>('home');
  const [selectedCategory, setSelectedCategory] = useState<ScrapCategoryKey>('pcb');
  const [weightKg, setWeightKg] = useState<number>(14.5);
  const [showMoreSheet, setShowMoreSheet] = useState<boolean>(false);
  const [isOnline, setIsOnline] = useState<boolean>(navigator.onLine);

  const navigate = useNavigate();

  const t = VERNACULAR_TRANSLATIONS[language];

  useEffect(() => {
    const handleOnline = () => setIsOnline(true);
    const handleOffline = () => setIsOnline(false);
    window.addEventListener('online', handleOnline);
    window.addEventListener('offline', handleOffline);
    return () => {
      window.removeEventListener('online', handleOnline);
      window.removeEventListener('offline', handleOffline);
    };
  }, []);

  const changeLanguage = (lang: VernacularLanguage) => {
    setLanguage(lang);
    setGlobalLanguage(lang);
    void i18n.changeLanguage(lang);
    document.documentElement.lang = lang;
  };

  const navigateToField = (path: string) => {
    localStorage.setItem('ecobridges_collector_view', path === '/collector/field' ? 'field' : 'standard');
    navigate(path);
  };

  const bottomNav: { key: 'home' | 'lot_creation' | 'price_board' | 'recycler_match' | 'more'; label: string; icon: React.ReactNode }[] = [
    { key: 'home', label: t.navHome, icon: <Home className="w-5 h-5" /> },
    { key: 'lot_creation', label: t.navScan, icon: <Scan className="w-5 h-5" /> },
    { key: 'price_board', label: t.navPrice, icon: <TrendingUp className="w-5 h-5" /> },
    { key: 'recycler_match', label: t.navJobs, icon: <Briefcase className="w-5 h-5" /> },
    { key: 'more', label: t.navMore, icon: <MoreHorizontal className="w-5 h-5" /> },
  ];

  const openScreen = (key: ActiveScreenKey) => {
    playAudioBeep(560, 'sine', 35);
    setShowMoreSheet(false);
    setActiveScreen(key);
  };

  const moreItems: { key: ActiveScreenKey; label: string; icon: React.ReactNode }[] = [
    { key: 'handover', label: t.moreReceiptQR, icon: <FileCheck className="w-4 h-4" /> },
    { key: 'earnings', label: t.moreEarnings, icon: <Wallet className="w-4 h-4" /> },
    { key: 'ivr_helpline', label: t.moreIVR, icon: <Phone className="w-4 h-4" /> },
    { key: 'safety', label: t.moreSafety, icon: <ShieldAlert className="w-4 h-4" /> },
  ];

  const renderActiveScreen = () => {
    switch (activeScreen) {
      case 'home':
        return (
          <ScreenHome
            language={language}
            isOffline={!isOnline}
            onSelectCategory={(cat) => {
              setSelectedCategory(cat);
              setActiveScreen('lot_creation');
            }}
            onNavigateToLotCreation={() => setActiveScreen('lot_creation')}
            onScanEWaste={() => setActiveScreen('lot_creation')}
          />
        );
      case 'lot_creation':
        return (
          <ScreenCameraReal
            language={language}
            onBack={() => setActiveScreen('home')}
          />
        );
      case 'price_board':
        return (
          <ScreenPriceBoard
            language={language}
            onSelectPriceItem={(item: CommodityPrice) => {
              setSelectedCategory(item.key);
              setActiveScreen('lot_creation');
            }}
          />
        );
      case 'recycler_match':
        return (
          <ScreenRecyclerMatch
            language={language}
            onAcceptRecycler={() => setActiveScreen('handover')}
          />
        );
      case 'handover':
        return (
          <ScreenHandoverReceipt
            language={language}
            receipt={{
              lotId: '#SC-4821',
              weightKg,
              priceTotal: Math.round(weightKg * 112),
            }}
            onNewHandover={() => setActiveScreen('home')}
          />
        );
      case 'earnings':
        return <ScreenEarnings language={language} />;
      case 'ivr_helpline':
        return <ScreenIVRHelpline language={language} />;
      case 'safety':
        return <ScreenSafetyAdvice language={language} />;
    }
  };

  return (
    <div className="relative min-h-screen bg-[#fbfbf9] flex flex-col">
      {/* ── Single Unified Header (ECOBRIDGES / Collector Sathi / user / lang / online) ── */}
      <header className="bg-white border-b border-gray-100 px-4 pt-4 pb-3 shrink-0">
        <div className="flex items-start justify-between gap-3">
          <div className="flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-xl bg-gradient-to-tr from-emerald-600 to-teal-500 text-white flex items-center justify-center shadow-md shadow-emerald-700/20 shrink-0">
              <Leaf className="w-5 h-5" />
            </div>
            <div>
              <div className="text-[10px] font-extrabold tracking-widest text-emerald-700 uppercase leading-none">
                {t.appName}
              </div>
              <h2 className="text-lg font-extrabold text-gray-900 leading-tight mt-0.5">
                {t.fieldViewTitle}
              </h2>
            </div>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <span
              className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold ${
                !isOnline
                  ? 'bg-amber-50 text-amber-800 border border-amber-300'
                  : 'bg-emerald-50 text-emerald-800 border border-emerald-300'
              }`}
            >
              {!isOnline ? (
                <>
                  <WifiOff className="w-3.5 h-3.5 text-amber-600" />
                  <span>{t.offlineMode}</span>
                </>
              ) : (
                <>
                  <Wifi className="w-3.5 h-3.5 text-emerald-600" />
                  <span>{t.onlineMode}</span>
                </>
              )}
            </span>
            <button
              type="button"
              onClick={() => navigateToField('/collector/dashboard')}
              className="px-2 py-1 rounded-lg text-[10px] font-bold bg-gray-100 text-gray-700 hover:bg-gray-200 transition"
            >
              <ArrowLeft className="w-3 h-3 inline mr-0.5" /> {t.standardView}
            </button>
          </div>
        </div>

        <p className="text-xs text-gray-500 mt-1.5">{t.fieldViewSubtitle}</p>

        {/* User name */}
        {user?.full_name && (
          <div className="mt-2 text-xs font-semibold text-gray-700 flex items-center gap-1.5">
            <User className="w-3.5 h-3.5 text-gray-400" /> {user.full_name}
          </div>
        )}

        {/* Single Language Selector */}
        <div className="mt-2.5 flex items-center bg-gray-100 p-1 rounded-xl text-xs font-bold border border-gray-200 w-fit">
          {(['hi', 'mr', 'en'] as VernacularLanguage[]).map((lang) => (
            <button
              key={lang}
              type="button"
              onClick={() => {
                changeLanguage(lang);
                playAudioBeep(520, 'sine', 40);
              }}
              className={`px-3 py-1.5 rounded-lg transition-all ${
                language === lang ? 'bg-emerald-600 text-white shadow-xs' : 'text-gray-600 hover:text-gray-900'
              }`}
            >
              {lang === 'hi' ? 'हिंदी' : lang === 'mr' ? 'मराठी' : 'EN'}
            </button>
          ))}
        </div>
      </header>

      {/* ── Active Screen Area ── */}
      <div className="flex-1 overflow-y-auto bg-[#fbfbf9]">
        {renderActiveScreen()}
      </div>

      {/* ── Single Bottom Navigation ── */}
      <nav className="h-16 bg-white border-t border-gray-100 px-1 flex items-stretch justify-around shrink-0">
        {bottomNav.map((tab) => {
          const isNavActive = tab.key === 'more' ? showMoreSheet : activeScreen === tab.key;
          return (
            <button
              key={tab.key}
              type="button"
              onClick={() => {
                if (tab.key === 'more') {
                  playAudioBeep(520, 'sine', 35);
                  setShowMoreSheet(true);
                } else {
                  openScreen(tab.key);
                }
              }}
              className={`flex flex-1 flex-col items-center justify-center gap-0.5 transition-colors ${
                isNavActive ? 'text-emerald-600 font-bold' : 'text-gray-400 hover:text-gray-600'
              }`}
            >
              {tab.icon}
              <span className="text-[10px] leading-none">{tab.label}</span>
            </button>
          );
        })}
      </nav>

      {/* ── More Sheet ── */}
      {showMoreSheet && (
        <div
          className="absolute inset-0 bg-black/40 z-40 flex items-end justify-center animate-fade-in backdrop-blur-xs"
          onClick={() => setShowMoreSheet(false)}
        >
          <div
            className="w-full max-w-[430px] bg-white rounded-t-3xl p-4 shadow-2xl animate-slide-up"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-gray-100 pb-2.5">
              <h4 className="text-sm font-bold text-gray-800">{t.navMore}</h4>
              <button
                type="button"
                onClick={() => setShowMoreSheet(false)}
                className="p-1 rounded-full text-gray-400 hover:text-gray-700 hover:bg-gray-100"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="grid grid-cols-2 gap-2.5 pt-3">
              {moreItems.map((item) => (
                <button
                  key={item.key}
                  type="button"
                  onClick={() => openScreen(item.key)}
                  className="flex items-center gap-2.5 p-3 rounded-2xl bg-gray-50 border border-gray-200 hover:border-emerald-300 hover:bg-emerald-50/40 transition-all text-left"
                >
                  <span className="w-8 h-8 rounded-xl bg-white border border-gray-200 flex items-center justify-center text-emerald-700 shrink-0">
                    {item.icon}
                  </span>
                  <span className="text-xs font-bold text-gray-800 leading-tight">
                    {item.label}
                  </span>
                </button>
              ))}

              <button
                type="button"
                onClick={() => {
                  setShowMoreSheet(false);
                  navigate('/collector/profile');
                }}
                className="flex items-center gap-2.5 p-3 rounded-2xl bg-gray-50 border border-gray-200 hover:border-emerald-300 hover:bg-emerald-50/40 transition-all text-left"
              >
                <span className="w-8 h-8 rounded-xl bg-white border border-gray-200 flex items-center justify-center text-emerald-700 shrink-0">
                  <User className="w-4 h-4" />
                </span>
                <span className="text-xs font-bold text-gray-800 leading-tight">
                  {t.moreProfile}
                </span>
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
