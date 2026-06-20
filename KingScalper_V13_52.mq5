//+------------------------------------------------------------------+
//|           KingScalper_V13_52.mq5                                 |
//|   V13.52 — 24/7 NonStop + News Filter + Algorithm Fix           |
//+------------------------------------------------------------------+
#property copyright "KingScalper V13.52 — 24/7 NonStop + News Filter"
#property version   "13.52"
#property strict
#property description "V13.52: News Filter (MQL5 Calendar) + Session Filter + Bug Fixes + 24/7"

#include <Trade/Trade.mqh>

//+------------------------------------------------------------------+
//| ENUMS                                                            |
//+------------------------------------------------------------------+
enum ENUM_MARKET_REGIME { REGIME_TRENDING=0, REGIME_SIDEWAYS=1, REGIME_VOLATILE=2, REGIME_SPIKE=3 };
enum ENUM_ENSEMBLE_BIAS { BIAS_BULL=1, BIAS_NEUTRAL=0, BIAS_BEAR=-1 };
enum ENUM_FORCE_REASON  { FORCE_NONE=0, FORCE_TECHNICAL=1, FORCE_INDICATOR=2, FORCE_TREND=3, FORCE_ALL=4 };

//+------------------------------------------------------------------+
//| GROUP 1: CORE                                                    |
//+------------------------------------------------------------------+
input group "═══ [CORE] Identity & Safety ═══"
input long   MagicNumber        = 13001;
input string TradeComment       = "KSV13_CHASER";
input int    SlippagePoints     = 50;
input int    MaxSpreadPoints    = 250;
input bool   DemoOnly           = true;
input bool   AllowLiveTrading   = false;
input string AllowedSymbols     = "*";

//+------------------------------------------------------------------+
//| GROUP 2: TIMEFRAME                                               |
//+------------------------------------------------------------------+
input group "═══ [TF] Timeframe Selection ═══"
input ENUM_TIMEFRAMES TF_Entry  = PERIOD_M1;
input ENUM_TIMEFRAMES TF_Medium = PERIOD_M5;
input ENUM_TIMEFRAMES TF_Large  = PERIOD_M15;
input ENUM_TIMEFRAMES TF_Macro  = PERIOD_H1;
input bool   EnableSwingMode    = true;
input double SwingTP_Pips       = 200.0;
input double SwingSL_Pips       = 0.0;

//+------------------------------------------------------------------+
//| GROUP 3: SESSION FILTER (24/7 control)                           |
//+------------------------------------------------------------------+
input group "═══ [SESSION] 24/7 Session Filter ═══"
input bool   UseSessionFilter   = false;   // false = 24/7 nonstop
input bool   TradeAsian         = true;    // Tokyo 00:00-09:00 GMT
input bool   TradeLondon        = true;    // London 07:00-16:00 GMT
input bool   TradeNewYork       = true;    // NY 12:00-21:00 GMT
input int    SessionGMTOffset   = 0;       // Sesuaikan dengan broker GMT

//+------------------------------------------------------------------+
//| GROUP 4: NEWS FILTER                                             |
//+------------------------------------------------------------------+
input group "═══ [NEWS] Economic Calendar Filter ═══"
input bool   UseNewsFilter         = true;   // Aktifkan filter berita
input int    NewsMinsBefore        = 30;     // Menit sebelum berita (stop entry)
input int    NewsMinsAfter         = 15;     // Menit setelah berita (stop entry)
input bool   FilterHighImpact      = true;   // Filter berita HIGH impact
input bool   FilterMediumImpact    = false;  // Filter berita MEDIUM impact
input bool   CloseOnHighImpact     = false;  // Tutup posisi saat berita HIGH
input string NewsCurrencies        = "";     // Kosong = semua; isi "USD,EUR,GBP" untuk spesifik
input bool   UseManualNewsBlock    = false;  // Manual block jam tertentu
input string ManualBlockTimes      = "08:30,14:30"; // Format HH:MM (koma pisah)

//+------------------------------------------------------------------+
//| GROUP 5: FORCE ENTRY                                             |
//+------------------------------------------------------------------+
input group "═══ [FORCE] Force Entry Logic ═══"
input bool   Force_EnableTechnical  = true;
input bool   Force_EnableIndicator  = true;
input bool   Force_EnableTrend      = true;
input int    Force_MinIndicators    = 4;
input bool   Force_UseEntryScore    = true;
input int    Force_MinEntryScore    = 40;
input double Force_TrendStrengthMin = 45.0;
input int    Force_ScalpSpacingPips = 14;
input int    Force_MaxLayersScalp   = 1000;
input int    Force_MaxLayersSwing   = 100;

//+------------------------------------------------------------------+
//| GROUP 6: LOT MANAGEMENT                                          |
//+------------------------------------------------------------------+
input group "═══ [LOT] Lot & Money Management ═══"
input double LotBase             = 0.02;
input double LotMultiplier       = 1.30;
input double LotMax              = 50.0;
input double TotalLotCap         = 60.0;
input bool   UseLinearLot        = false;
input double LotLinearStep       = 0.01;
input double LotBoostOnTrend     = 1.03;
input double LotBoostOnForce     = 1.11;

//+------------------------------------------------------------------+
//| GROUP 7: SCALP ENGINE                                            |
//+------------------------------------------------------------------+
input group "═══ [E1] Scalp Engine ═══"
input int    Scalp_MaxPositions   = 18;
input double Scalp_MinSpacingPips = 21.4;
input bool   Scalp_AggressiveGrid = true;

//+------------------------------------------------------------------+
//| GROUP 8: GRID ENGINE                                             |
//+------------------------------------------------------------------+
input group "═══ [E2] Grid Averaging ═══"
input double Grid_BasePips        = 13.7;
input double Grid_WidenFactor     = 1.18;
input int    Grid_MaxLayers       = 8;
input bool   Grid_UseATR          = true;
input double Grid_ATRMultiplier   = 0.60;
input double Grid_MinPips         = 12.3;
input double Grid_MaxPips         = 63.7;

//+------------------------------------------------------------------+
//| GROUP 9: SWING ENGINE                                            |
//+------------------------------------------------------------------+
input group "═══ [E3] Swing Engine ═══"
input double Swing_FiboLevel_1    = 0.382;
input double Swing_FiboLevel_2    = 0.500;
input double Swing_FiboLevel_3    = 0.618;
input double Swing_FiboLevel_4    = 0.786;
input int    Swing_FiboLookback   = 100;
input int    Swing_CooldownBars   = 2;
input double Swing_MinStructure   = 15.0;

//+------------------------------------------------------------------+
//| GROUP 10: SND ENGINE                                             |
//+------------------------------------------------------------------+
input group "═══ [SND] Supply & Demand Zone ═══"
input int    SND_Lookback         = 50;
input double SND_ZoneTolerance    = 0.5;
input double SND_MinImpulse       = 2.0;
input int    SND_MaxZoneAge       = 200;
input bool   SND_FreshOnly        = true;

//+------------------------------------------------------------------+
//| GROUP 11: SNR ENGINE                                             |
//+------------------------------------------------------------------+
input group "═══ [SNR] Support & Resistance ═══"
input int    SNR_SwingLookback    = 20;
input double SNR_Tolerance        = 0.4;
input int    SNR_MinTouches       = 1;
input int    SNR_PivotPeriod      = 5;

//+------------------------------------------------------------------+
//| GROUP 12: SMC ENGINE                                             |
//+------------------------------------------------------------------+
input group "═══ [SMC] Smart Money Concepts ═══"
input int    SMC_StructureLookback = 30;
input double SMC_BOSMinPips        = 5.0;
input int    SMC_OB_Lookback       = 10;
input double SMC_FVG_MinPips       = 3.0;
input int    SMC_LiqSweep_Bars     = 5;

//+------------------------------------------------------------------+
//| GROUP 13: RECOVERY ENGINE                                        |
//+------------------------------------------------------------------+
input group "═══ [E4] Recovery Engine ═══"
input double Recov_DDTrigger      = 25.0;
input double Recov_LotBoost       = 1.80;
input double Recov_GridPips       = 6.0;
input int    Recov_MaxAttempts    = 6;
input bool   Recov_FlipDir        = true;

//+------------------------------------------------------------------+
//| GROUP 14: INDICATORS                                             |
//+------------------------------------------------------------------+
input group "═══ [IND] MTF Indicator Parameters ═══"
input double SarStep        = 0.02;
input double SarMaximum     = 0.20;
input int    EMA_Fast       = 9;
input int    EMA_Mid        = 21;
input int    EMA_Slow       = 50;
input int    SMA_Trend      = 200;
input int    RSI_Period     = 14;
input double RSI_OB         = 70.0;
input double RSI_OS         = 30.0;
input int    MACD_Fast      = 12;
input int    MACD_Slow      = 26;
input int    MACD_Signal    = 9;
input int    MOM_Period     = 14;
input int    BullBear_Period = 13;
input int    ICHI_Tenkan    = 9;
input int    ICHI_Kijun     = 26;
input int    ICHI_Senkou    = 52;
input int    ATR_Period     = 14;
input int    ENV_Period     = 14;
input double ENV_Deviation  = 0.15;

//+------------------------------------------------------------------+
//| GROUP 15: BASKET MANAGEMENT                                      |
//+------------------------------------------------------------------+
input group "═══ [BASKET] Exit Management ═══"
input bool   UseBasketTP          = false;
input bool   UseBasketSL          = true;
input bool   UseOldBasketTrail    = false;
input bool   UseBasketBE          = false;
input double Basket_TPMoney       = 250.0;
input double Basket_SLMoney       = 335.0;
input double Basket_TrailStart    = 80.0;
input double Basket_TrailStep     = 35.0;
input double Basket_BEStartPips   = 50.0;
input double Basket_BELockPips    = 30.0;
input bool   UseMoneyLock         = true;
input double MoneyLockTrigger     = 41.0;
input double MoneyLockDrop        = 11.0;
input bool   UseBasketChaserSL    = true;
input double ChaserStartMoney     = 74.0;
input double ChaserLockMoney      = 33.0;
input double ChaserGivebackPct    = 33.6;
input double ChaserMinStepMoney   = 11.0;
input double ChaserHardLockPct    = 58.3;
input bool   UseTechCutLoss       = true;

input group "═══ [QC1000] Adaptive Basket Guard ═══"
input bool   UseAdaptiveBasketGuard = true;
input double AdaptiveGuardMinProfit = -15.0;
input double AdaptiveGuardMaxLoss   = 87.0;
input int    AdaptiveGuardLayerLimit= 5;

//+------------------------------------------------------------------+
//| GROUP 16: DAILY & EMERGENCY                                      |
//+------------------------------------------------------------------+
input group "═══ [GUARD] Daily & Emergency Limits ═══"
input double Daily_MaxLossPct      = 40.0;
input double Daily_ProfitTargetPct = 30.0;
input double Emergency_MarginMin   = 100.0;
input double Emergency_LoadMax     = 90.0;
input bool   StopOnDailyProfit     = false;

//+------------------------------------------------------------------+
//| GROUP 17: DISPLAY                                                |
//+------------------------------------------------------------------+
input group "═══ [UI] Panel Display ═══"
input bool ShowPanel = true;

//+------------------------------------------------------------------+
//| GLOBAL STATE                                                     |
//+------------------------------------------------------------------+
CTrade trade;
MqlTick tick;

ENUM_MARKET_REGIME regime     = REGIME_TRENDING;
int    trendDir       = 0;
int    bigTrendDir    = 0;
int    smallTrendDir  = 0;
double trendStrength  = 50.0;

ENUM_ENSEMBLE_BIAS ensembleBias    = BIAS_NEUTRAL;
int    ensembleBullVotes           = 0;
int    ensembleBearVotes           = 0;
double ensembleConfidence          = 0.0;

double xgbWeight_SAR=1.0, xgbWeight_EMA=1.0, xgbWeight_MACD=1.0;
double xgbWeight_RSI=1.0, xgbWeight_MOM=1.0, xgbWeight_ICHI=1.0;
double xgbWeight_FIBO=1.0, xgbWeight_OB=1.0, xgbWeight_BB=1.0;

double recentTradePnL[10];
int    recentTradeCount = 0;

// SND STATE
struct SND_Zone { double top,bottom; bool isBullish,isFresh,valid; int barCreated; };
SND_Zone sndZones[20];
int sndZoneCount = 0;
bool sndDemandActive = false, sndSupplyActive = false;
double sndDemandTop=0, sndDemandBot=0, sndSupplyTop=0, sndSupplyBot=0;

// SNR STATE
double snrSupport[10], snrResistance[10];
int    snrSupportCount=0, snrResistCount=0;
bool   snrNearSupport=false, snrNearResist=false;
double snrNearestSup=0, snrNearestRes=0;

// SMC STATE
bool smcBOS_Bull=false, smcBOS_Bear=false;
bool smcCHoCH_Bull=false, smcCHoCH_Bear=false;
bool smcOB_Bull=false, smcOB_Bear=false;
bool smcFVG_Bull=false, smcFVG_Bear=false;
bool smcSweep_Bull=false, smcSweep_Bear=false;
double smcLastSwingHigh=0, smcLastSwingLow=0;

// Force entry
ENUM_FORCE_REASON lastForceReason = FORCE_NONE;
bool   forceEntryBull=false, forceEntryBear=false;
string forceTriggerLog="";

// Scores & confirmations
int    scoreB=0, scoreS=0;
int    confirmB=0, confirmS=0;
int    buyLayers=0, sellLayers=0;
double lastBuyPrice=0, lastSellPrice=0;

// Basket state
double basketFloat=0, basketPeak=0;
double basketPeakPips=0, basketFloatPips=0;
double basketLockMoney=0, basketLockPips=0;
bool   bBE=false, bTrail=false, bMoneyLock=false;
double basketChaserSL=0, basketChaserPeak=0;
bool   bChaser=false;

// Daily
double dayBalance=0, dayLossLimit=0, dayProfitLimit=0;
datetime dayStart=0;
bool   tradingBlocked=false;
string blockReason="";
string entryLog="Initializing";
string engineLog="BOOT";
datetime lastEntryTime=0, lastBarM1=0, lastBarM5=0;
int    recovAttempts=0, swingCooldown=0, currentBar=0;

// News filter state
bool   newsBlocked    = false;
string newsBlockInfo  = "";
datetime lastNewsCheck = 0;

// Session state
bool   sessionBlocked = false;
string sessionInfo    = "24/7";

// Indicator values
double sarM1=0, sarM5=0, sarM15=0, sarH1=0;
double atrVal=0, atrPips=0, rsiM5=0;
double fiboHigh=0, fiboLow=0, fiboRange=0;
double fiboLevel382=0, fiboLevel500=0, fiboLevel618=0, fiboLevel786=0;
bool   obBull=false, obBear=false;
double obBullLow=0, obBearHigh=0;
string stSAR[4], stMACD[4], stRSI[4], stMOM[4], stIchi[4];

bool grp_SAR_B=false, grp_SAR_S=false;
bool grp_EMA_B=false, grp_EMA_S=false;
bool grp_MACD_B=false,grp_MACD_S=false;
bool grp_RSI_B=false, grp_RSI_S=false;
bool grp_MOM_B=false, grp_MOM_S=false;
bool grp_ICHI_B=false,grp_ICHI_S=false;
bool grp_FIBO_B=false,grp_FIBO_S=false;
bool grp_OB_B=false,  grp_OB_S=false;
bool grp_BB_B=false,  grp_BB_S=false;

int hSar[4], hRSI[4], hMACD[4], hEnv[4];
int hEMA9[4], hEMA21[4], hSMA50[4], hSMA200[4];
int hMom[4], hBull[4], hBear[4], hIchi[4], hATR[4];

//+------------------------------------------------------------------+
//| INIT / DEINIT                                                    |
//+------------------------------------------------------------------+
int OnInit()
{
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(SlippagePoints);

   bool live=(AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_REAL);
   if((DemoOnly||!AllowLiveTrading)&&live)
   { tradingBlocked=true; blockReason="Live blocked. Set DemoOnly=false & AllowLiveTrading=true"; }

   if(!IsSymbolAllowed())
   { tradingBlocked=true; blockReason="Symbol not allowed: "+AllowedSymbols; }

   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      Print("[KSV13] WARNING: Akun bukan mode HEDGING.");

   if(!InitIndicators()) return INIT_FAILED;
   ResetDaily();
   ArrayInitialize(recentTradePnL,0);
   sndZoneCount=0; snrSupportCount=0; snrResistCount=0;
   Print("[KSV13] V13.52 init: 24/7 + News Filter + Bug Fixes.");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int r)
{ ReleaseIndicators(); ObjectsDeleteAll(0,"KSV13_"); Comment(""); }

//+------------------------------------------------------------------+
//| MAIN TICK                                                        |
//+------------------------------------------------------------------+
void OnTick()
{
   if(!SymbolInfoTick(_Symbol,tick)) return;

   ReadAllIndicators();
   ComputeGroupConfirmations();
   ComputeTrend();
   ComputeRegime();
   RunEnsembleML();

   RunSNDEngine();
   RunSNREngine();
   RunSMCEngine();
   ComputeForceEntry();

   // [FIX V13.52] Score dihitung SETELAH semua engine, bukan ditimpa oleh Ensemble
   ComputeFinalScore();

   UpdateBasket();
   CheckDaily();

   // Session & News check setiap 30 detik
   if(TimeCurrent()-lastNewsCheck >= 30)
   { CheckSessionFilter(); CheckNewsFilter(); lastNewsCheck=TimeCurrent(); }

   if(CheckEmergency()) { DrawPanel(); return; }
   ManageBasket();
   DrawPanel();

   if(tradingBlocked||newsBlocked||sessionBlocked) return;

   bool newM1=IsNewBar(TF_Entry,lastBarM1);
   bool newM5=IsNewBar(TF_Medium,lastBarM5);
   if(newM1){ lastBarM1=iTime(_Symbol,TF_Entry,0); currentBar++; }
   if(newM5)  lastBarM5=iTime(_Symbol,TF_Medium,0);

   double spreadPips=(tick.ask-tick.bid)/PipSize();
   if(spreadPips>MaxSpreadPoints){ entryLog="Spread "+DoubleToString(spreadPips,1)+"p > max"; return; }

   RunAllEngines(newM1,newM5);
   if(newM1||newM5) lastEntryTime=TimeCurrent();
}

//+------------------------------------------------------------------+
//| [V13.52 NEW] COMPUTE FINAL SCORE — Tidak ditimpa Ensemble       |
//| BUG FIX: Di V13.51 scoreB/scoreS ditimpa di RunEnsembleML()    |
//+------------------------------------------------------------------+
void ComputeFinalScore()
{
   // Score gabungan dari semua sumber
   int sB=0, sS=0;
   sB += sndDemandActive ? 8 : 0;
   sB += snrNearSupport  ? 7 : 0;
   sB += (smcBOS_Bull||smcCHoCH_Bull||smcOB_Bull||smcFVG_Bull||smcSweep_Bull) ? 15 : 0;
   sB += grp_FIBO_B ? 5 : 0;
   sB += (int)MathRound((double)confirmB/9.0*45.0);
   sB += (trendDir==1 && smallTrendDir==1) ? 20 : 0;
   sB += (ensembleBias==BIAS_BULL) ? (int)MathRound(ensembleConfidence*20) : 0;
   scoreB = (int)MathMin(100, sB);

   sS += sndSupplyActive ? 8 : 0;
   sS += snrNearResist   ? 7 : 0;
   sS += (smcBOS_Bear||smcCHoCH_Bear||smcOB_Bear||smcFVG_Bear||smcSweep_Bear) ? 15 : 0;
   sS += grp_FIBO_S ? 5 : 0;
   sS += (int)MathRound((double)confirmS/9.0*45.0);
   sS += (trendDir==-1 && smallTrendDir==-1) ? 20 : 0;
   sS += (ensembleBias==BIAS_BEAR) ? (int)MathRound(ensembleConfidence*20) : 0;
   scoreS = (int)MathMin(100, sS);
}

//+------------------------------------------------------------------+
//| [V13.52 NEW] SESSION FILTER                                      |
//+------------------------------------------------------------------+
void CheckSessionFilter()
{
   if(!UseSessionFilter) { sessionBlocked=false; sessionInfo="24/7 ALL"; return; }

   MqlDateTime dt;
   datetime gmtTime = TimeCurrent() - SessionGMTOffset*3600;
   TimeToStruct(gmtTime, dt);
   int h = dt.hour;

   bool inAsian = (h>=0  && h<9);
   bool inLondon= (h>=7  && h<16);
   bool inNY    = (h>=12 && h<21);

   bool allowed = (inAsian && TradeAsian) ||
                  (inLondon && TradeLondon) ||
                  (inNY    && TradeNewYork);

   // Jika tidak ada sesi aktif tapi semua true, tetap trading
   if(!inAsian && !inLondon && !inNY) allowed=true; // Weekend/quiet = tetap jalan

   sessionBlocked = !allowed;
   sessionInfo = string(h)+":xx GMT | "+(inAsian?"ASIA ":"")+(inLondon?"LON ":"")+(inNY?"NY":"");
}

//+------------------------------------------------------------------+
//| [V13.52 NEW] NEWS FILTER — MQL5 Calendar API                   |
//+------------------------------------------------------------------+
void CheckNewsFilter()
{
   if(!UseNewsFilter) { newsBlocked=false; newsBlockInfo="News OFF"; return; }

   newsBlocked  = false;
   newsBlockInfo= "News OK";

   // --- Manual Block Times ---
   if(UseManualNewsBlock && StringLen(ManualBlockTimes)>0)
   {
      MqlDateTime dt; TimeToStruct(TimeCurrent(), dt);
      string blocks[]; int cnt=StringSplit(ManualBlockTimes,',',blocks);
      for(int i=0;i<cnt;i++)
      {
         string parts[]; StringSplit(StringTrimRight(StringTrimLeft(blocks[i])),':',parts);
         if(ArraySize(parts)<2) continue;
         int bh=(int)StringToInteger(parts[0]);
         int bm=(int)StringToInteger(parts[1]);
         int nowMins=dt.hour*60+dt.min;
         int blkMins=bh*60+bm;
         if(MathAbs(nowMins-blkMins)<=NewsMinsBefore)
         { newsBlocked=true; newsBlockInfo="MANUAL BLOCK "+blocks[i]; return; }
      }
   }

   // --- MQL5 Economic Calendar API ---
   datetime tFrom = TimeCurrent() - NewsMinsBefore*60;
   datetime tTo   = TimeCurrent() + NewsMinsAfter*60;

   MqlCalendarValue values[];
   if(CalendarValueHistory(values, tFrom, tTo, NULL, NULL) <= 0) return;

   // Parse pair currencies dari symbol
   string sym = _Symbol;
   string cur1="", cur2="";
   if(StringLen(sym)>=6){ cur1=StringSubstr(sym,0,3); cur2=StringSubstr(sym,3,3); }

   for(int i=0; i<ArraySize(values); i++)
   {
      MqlCalendarEvent ev;
      if(!CalendarEventById(values[i].event_id, ev)) continue;

      // Filter berdasarkan impact
      bool isHigh   = (ev.importance == CALENDAR_IMPORTANCE_HIGH);
      bool isMedium = (ev.importance == CALENDAR_IMPORTANCE_MODERATE);
      if(!isHigh && !(FilterMediumImpact && isMedium)) continue;

      // Filter berdasarkan currency
      string evCur = ev.currency;
      bool currMatch = false;
      if(StringLen(NewsCurrencies)==0)
      {
         // Tidak filter currency = blokir semua
         currMatch = true;
      }
      else
      {
         string cList[]; StringSplit(NewsCurrencies,',',cList);
         for(int c=0;c<ArraySize(cList);c++)
            if(StringTrimRight(StringTrimLeft(cList[c]))==evCur){ currMatch=true; break; }
      }
      // Hanya blokir jika currency relevan dengan pair yang ditradingkan
      if(!currMatch && evCur!=cur1 && evCur!=cur2) continue;

      newsBlocked = true;
      newsBlockInfo = "NEWS: "+evCur+" "+ev.name+" ["+
                      (isHigh?"HIGH":"MED")+"] "+
                      TimeToString(values[i].time, TIME_MINUTES);

      // Tutup posisi jika berita HIGH impact dan option aktif
      if(isHigh && CloseOnHighImpact && TotalPositions()>0)
         CloseAll("HIGH_IMPACT_NEWS");

      return;
   }
}

//+------------------------------------------------------------------+
//| SND ENGINE                                                       |
//+------------------------------------------------------------------+
void RunSNDEngine()
{
   double minImpulse=atrVal*SND_MinImpulse;
   double curClose=iClose(_Symbol,TF_Medium,1);
   double zoneTol=atrVal*SND_ZoneTolerance;

   int lookback=MathMin(SND_Lookback,iBars(_Symbol,TF_Medium)-5);
   for(int i=3;i<lookback;i++)
   {
      double c0=iClose(_Symbol,TF_Medium,i);
      double h0=iHigh(_Symbol,TF_Medium,i);
      double l0=iLow(_Symbol,TF_Medium,i);
      double o0=iOpen(_Symbol,TF_Medium,i);
      double bodySize=MathAbs(c0-o0);

      if(c0>o0 && bodySize>=minImpulse)
      {
         bool alreadyHave=false;
         for(int z=0;z<sndZoneCount;z++)
            if(sndZones[z].isBullish&&MathAbs(sndZones[z].bottom-l0)<zoneTol){alreadyHave=true;break;}
         if(!alreadyHave && sndZoneCount<20)
         {
            sndZones[sndZoneCount].top=o0; sndZones[sndZoneCount].bottom=l0;
            sndZones[sndZoneCount].isBullish=true; sndZones[sndZoneCount].barCreated=currentBar-i;
            sndZones[sndZoneCount].isFresh=true;   sndZones[sndZoneCount].valid=true;
            sndZoneCount++;
         }
      }
      if(c0<o0 && bodySize>=minImpulse)
      {
         bool alreadyHave=false;
         for(int z=0;z<sndZoneCount;z++)
            if(!sndZones[z].isBullish&&MathAbs(sndZones[z].top-h0)<zoneTol){alreadyHave=true;break;}
         if(!alreadyHave && sndZoneCount<20)
         {
            sndZones[sndZoneCount].top=h0; sndZones[sndZoneCount].bottom=o0;
            sndZones[sndZoneCount].isBullish=false; sndZones[sndZoneCount].barCreated=currentBar-i;
            sndZones[sndZoneCount].isFresh=true;    sndZones[sndZoneCount].valid=true;
            sndZoneCount++;
         }
      }
   }

   sndDemandActive=false; sndSupplyActive=false;
   for(int z=0;z<sndZoneCount;z++)
   {
      if(!sndZones[z].valid) continue;
      if((currentBar-sndZones[z].barCreated)>SND_MaxZoneAge){sndZones[z].valid=false;continue;}
      if(SND_FreshOnly && sndZones[z].isFresh)
      {
         if(sndZones[z].isBullish  && curClose<sndZones[z].bottom) sndZones[z].isFresh=false;
         if(!sndZones[z].isBullish && curClose>sndZones[z].top)    sndZones[z].isFresh=false;
      }
      if(sndZones[z].isBullish&&(!SND_FreshOnly||sndZones[z].isFresh))
         if(curClose>=sndZones[z].bottom-zoneTol&&curClose<=sndZones[z].top+zoneTol)
         { sndDemandActive=true; sndDemandTop=sndZones[z].top; sndDemandBot=sndZones[z].bottom; }
      if(!sndZones[z].isBullish&&(!SND_FreshOnly||sndZones[z].isFresh))
         if(curClose>=sndZones[z].bottom-zoneTol&&curClose<=sndZones[z].top+zoneTol)
         { sndSupplyActive=true; sndSupplyTop=sndZones[z].top; sndSupplyBot=sndZones[z].bottom; }
   }
}

//+------------------------------------------------------------------+
//| SNR ENGINE                                                       |
//+------------------------------------------------------------------+
void RunSNREngine()
{
   snrSupportCount=0; snrResistCount=0; snrNearSupport=false; snrNearResist=false;
   double tol=atrVal*SNR_Tolerance;
   double curC=iClose(_Symbol,TF_Medium,1);
   int lookB=MathMin(SNR_SwingLookback*3,iBars(_Symbol,TF_Medium)-5);

   for(int i=SNR_SwingLookback;i<lookB;i++)
   {
      double hCur=iHigh(_Symbol,TF_Medium,i);
      bool isSwingH=true;
      for(int j=1;j<=SNR_PivotPeriod;j++)
         if(iHigh(_Symbol,TF_Medium,i-j)>hCur||iHigh(_Symbol,TF_Medium,i+j)>hCur){isSwingH=false;break;}
      if(isSwingH && snrResistCount<10) snrResistance[snrResistCount++]=hCur;

      double lCur=iLow(_Symbol,TF_Medium,i);
      bool isSwingL=true;
      for(int j=1;j<=SNR_PivotPeriod;j++)
         if(iLow(_Symbol,TF_Medium,i-j)<lCur||iLow(_Symbol,TF_Medium,i+j)<lCur){isSwingL=false;break;}
      if(isSwingL && snrSupportCount<10) snrSupport[snrSupportCount++]=lCur;
   }

   double ph=iHigh(_Symbol,TF_Macro,1), pl=iLow(_Symbol,TF_Macro,1), pc=iClose(_Symbol,TF_Macro,1);
   double pivot=(ph+pl+pc)/3.0;
   double r1=2*pivot-pl, r2=pivot+(ph-pl), s1=2*pivot-ph, s2=pivot-(ph-pl);
   if(snrResistCount<9){snrResistance[snrResistCount++]=r1; snrResistance[snrResistCount++]=r2;}
   if(snrSupportCount<9){snrSupport[snrSupportCount++]=s1; snrSupport[snrSupportCount++]=s2;}

   for(int i=0;i<snrSupportCount;i++)
      if(MathAbs(curC-snrSupport[i])<=tol&&curC>=snrSupport[i]-tol)
      { snrNearSupport=true; snrNearestSup=snrSupport[i]; break; }
   for(int i=0;i<snrResistCount;i++)
      if(MathAbs(curC-snrResistance[i])<=tol&&curC<=snrResistance[i]+tol)
      { snrNearResist=true; snrNearestRes=snrResistance[i]; break; }
}

//+------------------------------------------------------------------+
//| SMC ENGINE                                                       |
//+------------------------------------------------------------------+
void RunSMCEngine()
{
   smcBOS_Bull=smcBOS_Bear=smcCHoCH_Bull=smcCHoCH_Bear=false;
   smcOB_Bull=smcOB_Bear=smcFVG_Bull=smcFVG_Bear=smcSweep_Bull=smcSweep_Bear=false;

   int lookback=MathMin(SMC_StructureLookback,iBars(_Symbol,TF_Medium)-5);
   double curClose=iClose(_Symbol,TF_Medium,1);
   double curHigh=iHigh(_Symbol,TF_Medium,1);
   double curLow=iLow(_Symbol,TF_Medium,1);
   double bosMin=SMC_BOSMinPips*PipSize();
   double fvgMin=SMC_FVG_MinPips*PipSize();

   double prevSwingHigh=0, prevSwingLow=999999;
   for(int i=2;i<lookback;i++)
   {
      double h=iHigh(_Symbol,TF_Medium,i), l=iLow(_Symbol,TF_Medium,i);
      if(h>prevSwingHigh&&h>iHigh(_Symbol,TF_Medium,i-1)&&h>iHigh(_Symbol,TF_Medium,i+1)) prevSwingHigh=h;
      if(l<prevSwingLow &&l<iLow(_Symbol,TF_Medium,i-1) &&l<iLow(_Symbol,TF_Medium,i+1))  prevSwingLow=l;
   }
   smcLastSwingHigh=prevSwingHigh; smcLastSwingLow=prevSwingLow;

   if(prevSwingHigh>0    && curHigh>prevSwingHigh+bosMin) smcBOS_Bull=true;
   if(prevSwingLow<999999&& curLow<prevSwingLow-bosMin)   smcBOS_Bear=true;
   if(bigTrendDir==-1 && smcBOS_Bull) smcCHoCH_Bull=true;
   if(bigTrendDir== 1 && smcBOS_Bear) smcCHoCH_Bear=true;

   for(int i=1;i<SMC_OB_Lookback;i++)
   {
      double obO=iOpen(_Symbol,TF_Medium,i+1), obC=iClose(_Symbol,TF_Medium,i+1);
      double imO=iOpen(_Symbol,TF_Medium,i),   imC=iClose(_Symbol,TF_Medium,i);
      double imMove=MathAbs(imC-imO);
      if(obC<obO&&imC>imO&&imMove>=atrVal*1.5&&curClose>=obC-atrVal*0.3&&curClose<=obO+atrVal*0.3){smcOB_Bull=true;break;}
      if(obC>obO&&imC<imO&&imMove>=atrVal*1.5&&curClose>=imO-atrVal*0.3&&curClose<=obC+atrVal*0.3){smcOB_Bear=true;break;}
   }

   for(int i=2;i<MathMin(15,lookback);i++)
   {
      double h1=iHigh(_Symbol,TF_Medium,i+1), l1=iLow(_Symbol,TF_Medium,i+1);
      double h3=iHigh(_Symbol,TF_Medium,i-1), l3=iLow(_Symbol,TF_Medium,i-1);
      if(l3>h1&&l3-h1>=fvgMin&&curClose>=h1&&curClose<=l3){smcFVG_Bull=true;break;}
      if(h3<l1&&l1-h3>=fvgMin&&curClose>=h3&&curClose<=l1){smcFVG_Bear=true;break;}
   }

   for(int i=1;i<SMC_LiqSweep_Bars+1;i++)
   {
      double sH=iHigh(_Symbol,TF_Medium,i), sL=iLow(_Symbol,TF_Medium,i), sC=iClose(_Symbol,TF_Medium,i);
      if(sL<prevSwingLow-bosMin&&sC>sL+atrVal*0.5&&curClose>sC){smcSweep_Bull=true;break;}
      if(sH>prevSwingHigh+bosMin&&sC<sH-atrVal*0.5&&curClose<sC){smcSweep_Bear=true;break;}
   }
}

//+------------------------------------------------------------------+
//| COMPUTE FORCE ENTRY                                              |
//+------------------------------------------------------------------+
void ComputeForceEntry()
{
   forceEntryBull=false; forceEntryBear=false;
   lastForceReason=FORCE_NONE; forceTriggerLog="";

   bool techBull=false, techBear=false;
   if(Force_EnableTechnical)
   {
      if(sndDemandActive) techBull=true;
      if(sndSupplyActive) techBear=true;
      if(snrNearSupport)  techBull=true;
      if(snrNearResist)   techBear=true;
      if(smcBOS_Bull||smcCHoCH_Bull||smcOB_Bull||smcFVG_Bull||smcSweep_Bull) techBull=true;
      if(smcBOS_Bear||smcCHoCH_Bear||smcOB_Bear||smcFVG_Bear||smcSweep_Bear) techBear=true;
      if(grp_FIBO_B) techBull=true;
      if(grp_FIBO_S) techBear=true;
   }

   bool indBull=false, indBear=false;
   if(Force_EnableIndicator)
   {
      int cB=(grp_SAR_B?1:0)+(grp_EMA_B?1:0)+(grp_MACD_B?1:0)+(grp_RSI_B?1:0)+(grp_MOM_B?1:0)+(grp_ICHI_B?1:0)+(grp_OB_B?1:0)+(grp_BB_B?1:0);
      int cS=(grp_SAR_S?1:0)+(grp_EMA_S?1:0)+(grp_MACD_S?1:0)+(grp_RSI_S?1:0)+(grp_MOM_S?1:0)+(grp_ICHI_S?1:0)+(grp_OB_S?1:0)+(grp_BB_S?1:0);
      if(cB>=Force_MinIndicators) indBull=true;
      if(cS>=Force_MinIndicators) indBear=true;
   }

   bool trendBull=false, trendBear=false;
   if(Force_EnableTrend&&trendStrength>=Force_TrendStrengthMin)
   {
      if(trendDir==1  && smallTrendDir==1)  trendBull=true;
      if(trendDir==-1 && smallTrendDir==-1) trendBear=true;
   }

   // Score dihitung di ComputeFinalScore() sekarang — tidak di sini
   // Gunakan scoreB/scoreS yang sudah dihitung
   if(Force_UseEntryScore)
   {
      if(scoreB<Force_MinEntryScore){ techBull=false; indBull=false; trendBull=false; }
      if(scoreS<Force_MinEntryScore){ techBear=false; indBear=false; trendBear=false; }
   }

   if(techBull||indBull||trendBull)
   {
      forceEntryBull=true;
      if(techBull&&indBull&&trendBull)  { lastForceReason=FORCE_ALL;      forceTriggerLog="ALL[Tech+Ind+Trend]"; }
      else if(techBull)                 { lastForceReason=FORCE_TECHNICAL; forceTriggerLog="Tech[";
         if(sndDemandActive) forceTriggerLog+="SND ";
         if(snrNearSupport)  forceTriggerLog+="SNR ";
         if(smcBOS_Bull)     forceTriggerLog+="BOS ";
         if(smcCHoCH_Bull)   forceTriggerLog+="CHoCH ";
         if(smcOB_Bull)      forceTriggerLog+="OB ";
         if(smcFVG_Bull)     forceTriggerLog+="FVG ";
         if(smcSweep_Bull)   forceTriggerLog+="SWEEP ";
         if(grp_FIBO_B)      forceTriggerLog+="FIBO ";
         forceTriggerLog+="]"; }
      else if(indBull)  { lastForceReason=FORCE_INDICATOR; forceTriggerLog="Ind[conf="+string(confirmB)+"]"; }
      else if(trendBull){ lastForceReason=FORCE_TREND;     forceTriggerLog="Trend["+DirStr(trendDir)+DoubleToString(trendStrength,0)+"%]"; }
   }
   if(techBear||indBear||trendBear)
   {
      forceEntryBear=true;
      if(techBear&&indBear&&trendBear) forceTriggerLog+="|BEAR:ALL";
      else if(techBear)                forceTriggerLog+="|BEAR:Tech";
      else if(indBear)                 forceTriggerLog+="|BEAR:Ind";
      else if(trendBear)               forceTriggerLog+="|BEAR:Trend";
   }

   if(forceEntryBull&&forceEntryBear)
   { if(trendDir>=0) forceEntryBear=false; else forceEntryBull=false; }
}

//+------------------------------------------------------------------+
//| ENSEMBLE ML ENGINE                                               |
//+------------------------------------------------------------------+
void RunEnsembleML()
{
   switch(regime)
   {
      case REGIME_TRENDING:
         xgbWeight_SAR=1.8;xgbWeight_EMA=2.0;xgbWeight_MACD=1.8;
         xgbWeight_RSI=0.6;xgbWeight_MOM=1.5;xgbWeight_ICHI=1.4;
         xgbWeight_FIBO=0.8;xgbWeight_OB=1.2;xgbWeight_BB=1.2; break;
      case REGIME_SIDEWAYS:
         xgbWeight_SAR=0.7;xgbWeight_EMA=0.6;xgbWeight_MACD=0.7;
         xgbWeight_RSI=2.0;xgbWeight_MOM=0.8;xgbWeight_ICHI=0.8;
         xgbWeight_FIBO=2.0;xgbWeight_OB=1.8;xgbWeight_BB=1.6; break;
      case REGIME_VOLATILE:
         xgbWeight_SAR=1.5;xgbWeight_EMA=1.0;xgbWeight_MACD=1.5;
         xgbWeight_RSI=1.2;xgbWeight_MOM=2.0;xgbWeight_ICHI=0.8;
         xgbWeight_FIBO=0.6;xgbWeight_OB=1.4;xgbWeight_BB=2.0; break;
      case REGIME_SPIKE:
         xgbWeight_SAR=2.5;xgbWeight_EMA=0.3;xgbWeight_MACD=0.5;
         xgbWeight_RSI=0.3;xgbWeight_MOM=2.5;xgbWeight_ICHI=0.3;
         xgbWeight_FIBO=0.2;xgbWeight_OB=0.5;xgbWeight_BB=1.5; break;
   }

   ENUM_TIMEFRAMES tfs[4]={TF_Entry,TF_Medium,TF_Large,TF_Macro};
   double tfW[4]={0.6,0.8,1.2,1.8};
   double totalBull=0, totalBear=0;

   for(int i=0;i<4;i++)
   {
      double curC=iClose(_Symbol,tfs[i],1);
      double sar=GetInd(hSar[i],0,1);
      double e9=GetInd(hEMA9[i],0,1),e21=GetInd(hEMA21[i],0,1),s50=GetInd(hSMA50[i],0,1);
      double mM=GetInd(hMACD[i],0,1),mS=GetInd(hMACD[i],1,1);

      if(curC>sar) totalBull+=xgbWeight_SAR*tfW[i]; else totalBear+=xgbWeight_SAR*tfW[i];
      if(curC>e9&&e9>e21&&e21>s50)    totalBull+=xgbWeight_EMA*tfW[i];
      else if(curC<e9&&e9<e21&&e21<s50) totalBear+=xgbWeight_EMA*tfW[i];
      if(mM>mS) totalBull+=xgbWeight_MACD*tfW[i]; else totalBear+=xgbWeight_MACD*tfW[i];
   }

   if(sndDemandActive) totalBull+=xgbWeight_OB*2.0;
   if(sndSupplyActive) totalBear+=xgbWeight_OB*2.0;
   if(smcBOS_Bull||smcCHoCH_Bull) totalBull+=xgbWeight_MACD*1.5;
   if(smcBOS_Bear||smcCHoCH_Bear) totalBear+=xgbWeight_MACD*1.5;
   if(smcOB_Bull||smcFVG_Bull||smcSweep_Bull) totalBull+=xgbWeight_OB;
   if(smcOB_Bear||smcFVG_Bear||smcSweep_Bear) totalBear+=xgbWeight_OB;
   if(snrNearSupport) totalBull+=xgbWeight_FIBO;
   if(snrNearResist)  totalBear+=xgbWeight_FIBO;

   double rsiAvg=(GetInd(hRSI[0],0,1)+GetInd(hRSI[1],0,1)+GetInd(hRSI[3],0,1))/3.0;
   if(rsiAvg<RSI_OS)      totalBull+=xgbWeight_RSI*1.5;
   else if(rsiAvg>RSI_OB) totalBear+=xgbWeight_RSI*1.5;
   else if(rsiAvg>55.0)   totalBull+=xgbWeight_RSI*0.5;
   else if(rsiAvg<45.0)   totalBear+=xgbWeight_RSI*0.5;

   double momM5=GetInd(hMom[1],0,1);
   if(momM5>100.5) totalBull+=xgbWeight_MOM; else if(momM5<99.5) totalBear+=xgbWeight_MOM;

   double tenH1=GetInd(hIchi[3],0,1),kijH1=GetInd(hIchi[3],1,1);
   if(tenH1>kijH1) totalBull+=xgbWeight_ICHI; else totalBear+=xgbWeight_ICHI;

   if(grp_FIBO_B) totalBull+=xgbWeight_FIBO;
   if(grp_FIBO_S) totalBear+=xgbWeight_FIBO;
   if(obBull)     totalBull+=xgbWeight_OB;
   if(obBear)     totalBear+=xgbWeight_OB;
   double bullP=GetInd(hBull[1],0,1), bearP=GetInd(hBear[1],0,1);
   if(bullP>0) totalBull+=xgbWeight_BB;
   if(bearP<0) totalBear+=xgbWeight_BB;

   double totalW=totalBull+totalBear;
   if(totalW<=0){ ensembleBias=BIAS_NEUTRAL; ensembleConfidence=0; return; }

   double bullPct=totalBull/totalW, bearPct=totalBear/totalW;
   ensembleBullVotes=(int)MathRound(totalBull);
   ensembleBearVotes=(int)MathRound(totalBear);

   if(bullPct>=0.50)      { ensembleBias=BIAS_BULL;    ensembleConfidence=bullPct; }
   else if(bearPct>=0.50) { ensembleBias=BIAS_BEAR;    ensembleConfidence=bearPct; }
   else                   { ensembleBias=BIAS_NEUTRAL;  ensembleConfidence=MathMax(bullPct,bearPct); }

   // [FIX V13.52] Hanya set confirmB/confirmS, TIDAK set scoreB/scoreS di sini
   if(ensembleBias==BIAS_BULL)
   { confirmB=(int)MathRound(ensembleConfidence*9); confirmS=9-confirmB; }
   else if(ensembleBias==BIAS_BEAR)
   { confirmS=(int)MathRound(ensembleConfidence*9); confirmB=9-confirmS; }
   else
   { confirmB=(int)MathRound(bullPct*9); confirmS=(int)MathRound(bearPct*9); }
}

//+------------------------------------------------------------------+
//| RUN ALL ENGINES                                                  |
//+------------------------------------------------------------------+
void RunAllEngines(bool newM1, bool newM5)
{
   if(GetDDPct()>=Recov_DDTrigger){ if(newM1) RunRecoveryEngine(); return; }
   if(newM1) RunScalpEngine();
   if(EnableSwingMode && newM5 && swingCooldown==0) RunSwingEngine();
   if(newM1) RunGridEngine();
   if(newM5 && swingCooldown>0) swingCooldown--;
}

//+------------------------------------------------------------------+
//| ENGINE 1 — SCALP                                                 |
//+------------------------------------------------------------------+
void RunScalpEngine()
{
   engineLog="E1:SCALP";
   if(TotalPositions()>=Scalp_MaxPositions) return;
   if(!TotalLotCheck()) return;
   if(!AdaptiveBasketGuardAllowsEntry()) return;

   bool scoreBuyOK =(!Force_UseEntryScore||scoreB>=Force_MinEntryScore);
   bool scoreSellOK=(!Force_UseEntryScore||scoreS>=Force_MinEntryScore);
   bool canBuy =(forceEntryBull||(ensembleBias==BIAS_BULL&&confirmB>=Force_MinIndicators))&&scoreBuyOK;
   bool canSell=(forceEntryBear||(ensembleBias==BIAS_BEAR&&confirmS>=Force_MinIndicators))&&scoreSellOK;

   if(canBuy&&canSell)
   { if(ensembleBias==BIAS_BULL||trendDir>=0) canSell=false; else canBuy=false; }

   double lotFactor=1.0;
   if(lastForceReason==FORCE_ALL)       lotFactor=LotBoostOnForce*1.2;
   else if(lastForceReason==FORCE_TECHNICAL) lotFactor=LotBoostOnForce;
   else if(lastForceReason==FORCE_TREND)     lotFactor=LotBoostOnTrend;
   if(trendDir!=0&&((canBuy&&trendDir==1)||(canSell&&trendDir==-1))) lotFactor*=LotBoostOnTrend;

   double spacingPips=(lastForceReason!=FORCE_NONE)?Force_ScalpSpacingPips:Scalp_MinSpacingPips;

   // [FIX V13.52] Jika canBuy DAN posisi buy sudah ada, cek spacing dulu sebelum return
   if(canBuy && buyLayers<Force_MaxLayersScalp)
   {
      bool tooClose=(lastBuyPrice>0&&(lastBuyPrice-tick.bid)/PipSize()<spacingPips);
      if(!tooClose)
      {
         double lot=NormLot(CalcLot(buyLayers+1,1)*lotFactor);
         if(lot>0&&OpenBuy(lot,"SC_B"+string(buyLayers+1)))
            entryLog="SCALP BUY L"+string(buyLayers)+" | "+forceTriggerLog+" sc="+string(scoreB);
      }
      return; // Satu arah per bar = desain intentional
   }

   if(canSell && sellLayers<Force_MaxLayersScalp)
   {
      bool tooClose=(lastSellPrice>0&&(tick.ask-lastSellPrice)/PipSize()<spacingPips);
      if(!tooClose)
      {
         double lot=NormLot(CalcLot(sellLayers+1,-1)*lotFactor);
         if(lot>0&&OpenSell(lot,"SC_S"+string(sellLayers+1)))
            entryLog="SCALP SELL L"+string(sellLayers)+" | "+forceTriggerLog+" sc="+string(scoreS);
      }
   }
}

//+------------------------------------------------------------------+
//| ENGINE 2 — GRID                                                  |
//+------------------------------------------------------------------+
void RunGridEngine()
{
   engineLog="E2:GRID";
   if(!AdaptiveBasketGuardAllowsEntry()) return;

   if(buyLayers>0&&buyLayers<Grid_MaxLayers&&GetSideProfit(1)<0&&TotalLotCheck())
   {
      double gridDist=CalcGridDist(buyLayers);
      double moved=(lastBuyPrice>0)?(lastBuyPrice-tick.bid)/PipSize():0;
      if(moved>=gridDist){ double lot=NormLot(CalcLot(buyLayers+1,1)); if(lot>0&&OpenBuy(lot,"GR_B"+string(buyLayers+1))) entryLog="GRID BUY L"+string(buyLayers)+" dist="+DoubleToString(moved,1)+"p"; }
   }
   if(sellLayers>0&&sellLayers<Grid_MaxLayers&&GetSideProfit(-1)<0&&TotalLotCheck())
   {
      double gridDist=CalcGridDist(sellLayers);
      double moved=(lastSellPrice>0)?(tick.ask-lastSellPrice)/PipSize():0;
      if(moved>=gridDist){ double lot=NormLot(CalcLot(sellLayers+1,-1)); if(lot>0&&OpenSell(lot,"GR_S"+string(sellLayers+1))) entryLog="GRID SELL L"+string(sellLayers)+" dist="+DoubleToString(moved,1)+"p"; }
   }
}

//+------------------------------------------------------------------+
//| ENGINE 3 — SWING                                                 |
//+------------------------------------------------------------------+
void RunSwingEngine()
{
   engineLog="E3:SWING";
   if(swingCooldown>0||!TotalLotCheck()) return;

   double curClose=iClose(_Symbol,TF_Macro,1);
   int hH=iHighest(_Symbol,TF_Macro,MODE_HIGH,(int)Swing_FiboLookback,1);
   int lL=iLowest(_Symbol, TF_Macro,MODE_LOW, (int)Swing_FiboLookback,1);
   double swH=iHigh(_Symbol,TF_Macro,hH), swL=iLow(_Symbol,TF_Macro,lL);
   double rng=swH-swL;
   if(rng<=0) return;

   double f382=swH-rng*Swing_FiboLevel_1, f500=swH-rng*Swing_FiboLevel_2;
   double f618=swH-rng*Swing_FiboLevel_3, f786=swH-rng*Swing_FiboLevel_4;
   double tol=atrPips*0.6*PipSize();

   bool nearFiboSupport=(MathAbs(curClose-f618)<tol||MathAbs(curClose-f786)<tol||MathAbs(curClose-f500)<tol||MathAbs(curClose-f382)<tol);
   bool swingBuy=nearFiboSupport&&(smcBOS_Bull||sndDemandActive||forceEntryBull||bigTrendDir==1);

   double r382=swL+rng*0.382, r500=swL+rng*0.500, r618=swL+rng*0.618;
   bool nearFiboResist=(MathAbs(curClose-r618)<tol||MathAbs(curClose-r500)<tol||MathAbs(curClose-r382)<tol);
   bool swingSell=nearFiboResist&&(smcBOS_Bear||sndSupplyActive||forceEntryBear||bigTrendDir==-1);

   if(swingBuy&&buyLayers<Force_MaxLayersSwing)
   { double lot=NormLot(CalcLot(buyLayers+1,1)*1.3); if(lot>0&&OpenBuy(lot,"SW_B")){ swingCooldown=Swing_CooldownBars; entryLog="SWING BUY Fibo+SMC"; } }
   else if(swingSell&&sellLayers<Force_MaxLayersSwing)
   { double lot=NormLot(CalcLot(sellLayers+1,-1)*1.3); if(lot>0&&OpenSell(lot,"SW_S")){ swingCooldown=Swing_CooldownBars; entryLog="SWING SELL Fibo+SMC"; } }
}

//+------------------------------------------------------------------+
//| ENGINE 4 — RECOVERY                                              |
//+------------------------------------------------------------------+
void RunRecoveryEngine()
{
   if(recovAttempts>=Recov_MaxAttempts){ entryLog="RECOV MAX reached."; engineLog="E4:RECOV_MAX"; return; }
   engineLog="E4:RECOV DD="+DoubleToString(GetDDPct(),1)+"%";
   int dir=(ensembleBias==BIAS_BULL)?1:((ensembleBias==BIAS_BEAR)?-1:trendDir);
   if(Recov_FlipDir)
   { if(GetSideProfit(1)<0&&GetSideProfit(-1)>=0) dir=-1; if(GetSideProfit(-1)<0&&GetSideProfit(1)>=0) dir=1; }
   if(dir==0) dir=(bigTrendDir!=0)?bigTrendDir:1;
   int layers=(dir==1)?buyLayers:sellLayers;
   if(CountDir(dir)==0&&TotalLotCheck())
   { double lot=NormLot(CalcLot(1,dir)*Recov_LotBoost); if(lot>0){ bool ok=(dir==1)?OpenBuy(lot,"R_"+string(recovAttempts+1)):OpenSell(lot,"R_"+string(recovAttempts+1)); if(ok){recovAttempts++;entryLog="RECOV #"+string(recovAttempts)+" "+DirStr(dir);}} return; }
   if(layers>0&&layers<Recov_MaxAttempts&&TotalLotCheck())
   { double lastP=(dir==1)?lastBuyPrice:lastSellPrice; double moved=(dir==1)?(lastP-tick.bid)/PipSize():(tick.ask-lastP)/PipSize(); if(moved>=Recov_GridPips){ double lot=NormLot(CalcLot(layers+1,dir)*Recov_LotBoost); if(lot>0){ bool ok=(dir==1)?OpenBuy(lot,"R_G"+string(layers+1)):OpenSell(lot,"R_G"+string(layers+1)); if(ok) entryLog="RECOV GRID L"+string(layers+1)+" "+DirStr(dir); } } }
}

//+------------------------------------------------------------------+
//| INDICATOR INIT                                                   |
//+------------------------------------------------------------------+
bool InitIndicators()
{
   ENUM_TIMEFRAMES tfs[4]={TF_Entry,TF_Medium,TF_Large,TF_Macro};
   for(int i=0;i<4;i++)
   {
      hSar[i]   =iSAR(_Symbol,tfs[i],SarStep,SarMaximum);
      hRSI[i]   =iRSI(_Symbol,tfs[i],RSI_Period,PRICE_CLOSE);
      hMACD[i]  =iMACD(_Symbol,tfs[i],MACD_Fast,MACD_Slow,MACD_Signal,PRICE_CLOSE);
      hEnv[i]   =iEnvelopes(_Symbol,tfs[i],ENV_Period,0,MODE_EMA,PRICE_CLOSE,ENV_Deviation);
      hEMA9[i]  =iMA(_Symbol,tfs[i],EMA_Fast,0,MODE_EMA,PRICE_CLOSE);
      hEMA21[i] =iMA(_Symbol,tfs[i],EMA_Mid,0,MODE_EMA,PRICE_CLOSE);
      hSMA50[i] =iMA(_Symbol,tfs[i],EMA_Slow,0,MODE_SMA,PRICE_CLOSE);
      hSMA200[i]=iMA(_Symbol,tfs[i],SMA_Trend,0,MODE_SMA,PRICE_CLOSE);
      hMom[i]   =iMomentum(_Symbol,tfs[i],MOM_Period,PRICE_CLOSE);
      hBull[i]  =iBullsPower(_Symbol,tfs[i],BullBear_Period);
      hBear[i]  =iBearsPower(_Symbol,tfs[i],BullBear_Period);
      hIchi[i]  =iIchimoku(_Symbol,tfs[i],ICHI_Tenkan,ICHI_Kijun,ICHI_Senkou);
      hATR[i]   =iATR(_Symbol,tfs[i],ATR_Period);
      if(hSar[i]==INVALID_HANDLE||hRSI[i]==INVALID_HANDLE||hATR[i]==INVALID_HANDLE)
      { Print("[KSV13] Indicator init FAILED TF[",i,"] Error=",GetLastError()); return false; }
   }
   return true;
}

void ReleaseIndicators()
{
   for(int i=0;i<4;i++)
   { IndicatorRelease(hSar[i]);IndicatorRelease(hRSI[i]);IndicatorRelease(hMACD[i]);
     IndicatorRelease(hEnv[i]);IndicatorRelease(hEMA9[i]);IndicatorRelease(hEMA21[i]);
     IndicatorRelease(hSMA50[i]);IndicatorRelease(hSMA200[i]);IndicatorRelease(hMom[i]);
     IndicatorRelease(hBull[i]);IndicatorRelease(hBear[i]);IndicatorRelease(hIchi[i]);IndicatorRelease(hATR[i]); }
}

//+------------------------------------------------------------------+
//| READ ALL INDICATORS                                              |
//+------------------------------------------------------------------+
void ReadAllIndicators()
{
   double buf[1];
   if(CopyBuffer(hSar[0],0,0,1,buf)==1) sarM1=buf[0];
   if(CopyBuffer(hSar[1],0,0,1,buf)==1) sarM5=buf[0];
   if(CopyBuffer(hSar[2],0,0,1,buf)==1) sarM15=buf[0];
   if(CopyBuffer(hSar[3],0,0,1,buf)==1) sarH1=buf[0];
   if(CopyBuffer(hATR[1],0,0,1,buf)==1){ atrVal=buf[0]; atrPips=atrVal/PipSize(); }
   if(CopyBuffer(hRSI[1],0,0,1,buf)==1) rsiM5=buf[0];

   obBull=obBear=false;
   for(int i=1;i<=20;i++)
   { double o=iOpen(_Symbol,TF_Medium,i),c=iClose(_Symbol,TF_Medium,i);
     if(c>o&&!obBull){obBullLow=o;obBull=true;} if(c<o&&!obBear){obBearHigh=o;obBear=true;} if(obBull&&obBear) break; }

   int hIdx=iHighest(_Symbol,TF_Medium,MODE_HIGH,(int)Swing_FiboLookback,1);
   int lIdx=iLowest(_Symbol,TF_Medium,MODE_LOW,(int)Swing_FiboLookback,1);
   if(hIdx>=0) fiboHigh=iHigh(_Symbol,TF_Medium,hIdx);
   if(lIdx>=0) fiboLow=iLow(_Symbol,TF_Medium,lIdx);
   fiboRange=fiboHigh-fiboLow;
   if(fiboRange>0){ fiboLevel382=fiboHigh-fiboRange*0.382; fiboLevel500=fiboHigh-fiboRange*0.500; fiboLevel618=fiboHigh-fiboRange*0.618; fiboLevel786=fiboHigh-fiboRange*0.786; }

   ENUM_TIMEFRAMES tfs[4]={TF_Entry,TF_Medium,TF_Large,TF_Macro};
   for(int i=0;i<4;i++)
   { double c=iClose(_Symbol,tfs[i],1); stSAR[i]=(c>GetInd(hSar[i],0,1))?"▲":"▼";
     double rs=GetInd(hRSI[i],0,1); stRSI[i]=(rs>55)?"▲":((rs<45)?"▼":"─");
     stMACD[i]=(GetInd(hMACD[i],0,1)>GetInd(hMACD[i],1,1))?"▲":"▼";
     stMOM[i]=(GetInd(hMom[i],0,1)>100)?"▲":"▼";
     double ten=GetInd(hIchi[i],0,1),kij=GetInd(hIchi[i],1,1); stIchi[i]=(ten>kij)?"▲":"▼"; }
}

//+------------------------------------------------------------------+
//| COMPUTE GROUP CONFIRMATIONS                                      |
//+------------------------------------------------------------------+
void ComputeGroupConfirmations()
{
   double curClose=iClose(_Symbol,TF_Entry,1);
   int sarBullCount=((tick.bid>sarM1)?1:0)+((tick.bid>sarM5)?1:0)+((tick.bid>sarM15)?1:0)+((tick.bid>sarH1)?1:0);
   grp_SAR_B=(sarBullCount>=2); grp_SAR_S=((4-sarBullCount)>=2);

   double e9=GetInd(hEMA9[1],0,0),e21=GetInd(hEMA21[1],0,0),s50=GetInd(hSMA50[1],0,0);
   grp_EMA_B=(e9>e21&&e21>s50&&curClose>e9); grp_EMA_S=(e9<e21&&e21<s50&&curClose<e9);

   int macdBull=0;
   for(int i=0;i<4;i++) if(GetInd(hMACD[i],0,1)>GetInd(hMACD[i],1,1)) macdBull++;
   grp_MACD_B=(macdBull>=2); grp_MACD_S=((4-macdBull)>=2);

   double rsiM1v=GetInd(hRSI[0],0,1),rsiM5v=GetInd(hRSI[1],0,1);
   double rsiAvg=(rsiM1v+rsiM5v)/2.0;
   grp_RSI_B=(rsiAvg<RSI_OS)||(rsiAvg>40.0&&rsiAvg<50.0);
   grp_RSI_S=(rsiAvg>RSI_OB)||(rsiAvg>50.0&&rsiAvg<60.0);
   if(rsiAvg>=50.0&&rsiAvg<=55.0){grp_RSI_B=false;grp_RSI_S=false;}

   double momM1=GetInd(hMom[0],0,1),momM5=GetInd(hMom[1],0,1);
   grp_MOM_B=(momM1>100.3&&momM5>100.3); grp_MOM_S=(momM1<99.7&&momM5<99.7);

   double tenM5=GetInd(hIchi[1],0,1),kijM5=GetInd(hIchi[1],1,1);
   double tenH1=GetInd(hIchi[3],0,1),kijH1=GetInd(hIchi[3],1,1);
   grp_ICHI_B=(tenM5>kijM5&&tenH1>kijH1); grp_ICHI_S=(tenM5<kijM5&&tenH1<kijH1);

   if(fiboRange>0)
   { double tol=MathMax(atrPips*0.3*PipSize(),fiboRange*0.025);
     grp_FIBO_B=(MathAbs(curClose-fiboLevel618)<tol||MathAbs(curClose-fiboLevel500)<tol||MathAbs(curClose-fiboLevel382)<tol||MathAbs(curClose-fiboLevel786)<tol);
     double r382=fiboLow+fiboRange*0.382,r500=fiboLow+fiboRange*0.500,r618=fiboLow+fiboRange*0.618;
     grp_FIBO_S=(MathAbs(curClose-r618)<tol||MathAbs(curClose-r500)<tol||MathAbs(curClose-r382)<tol);
     if(grp_FIBO_B&&grp_FIBO_S){grp_FIBO_B=false;grp_FIBO_S=false;} }
   else{grp_FIBO_B=false;grp_FIBO_S=false;}

   grp_OB_B=obBull&&(curClose>obBullLow); grp_OB_S=obBear&&(curClose<obBearHigh);

   double bullM5=GetInd(hBull[1],0,1),bearM5=GetInd(hBear[1],0,1);
   grp_BB_B=(bullM5>0.5); grp_BB_S=(bearM5<-0.5);

   confirmB=(grp_SAR_B?1:0)+(grp_EMA_B?1:0)+(grp_MACD_B?1:0)+(grp_RSI_B?1:0)+(grp_MOM_B?1:0)+(grp_ICHI_B?1:0)+(grp_FIBO_B?1:0)+(grp_OB_B?1:0)+(grp_BB_B?1:0);
   confirmS=(grp_SAR_S?1:0)+(grp_EMA_S?1:0)+(grp_MACD_S?1:0)+(grp_RSI_S?1:0)+(grp_MOM_S?1:0)+(grp_ICHI_S?1:0)+(grp_FIBO_S?1:0)+(grp_OB_S?1:0)+(grp_BB_S?1:0);
}

//+------------------------------------------------------------------+
//| TREND & REGIME                                                   |
//+------------------------------------------------------------------+
void ComputeTrend()
{
   int dM1=(tick.bid>sarM1)?1:-1,dM5=(tick.bid>sarM5)?1:-1;
   int dM15=(tick.bid>sarM15)?1:-1,dH1=(tick.bid>sarH1)?1:-1;
   double e9=GetInd(hEMA9[1],0,0),e21=GetInd(hEMA21[1],0,0),s50=GetInd(hSMA50[1],0,0);
   int emaV=(e9>e21&&e21>s50)?1:((e9<e21&&e21<s50)?-1:0);
   double mM=GetInd(hMACD[1],0,1),mS=GetInd(hMACD[1],1,1);
   int macdV=(mM>mS)?1:-1;
   double momV=GetInd(hMom[1],0,1);
   int momDir=(momV>100.3)?1:((momV<99.7)?-1:0);
   int bigVote=dH1*4+dM15*3+emaV*2+macdV;
   int smallVote=dM1*2+dM5*3+momDir;
   int totalVote=bigVote+smallVote;
   bigTrendDir=(bigVote>0)?1:((bigVote<0)?-1:0);
   smallTrendDir=(smallVote>0)?1:((smallVote<0)?-1:0);
   trendDir=(totalVote>0)?1:((totalVote<0)?-1:0);
   trendStrength=MathMin(100.0,25.0+MathAbs(totalVote)*5.5);
}

void ComputeRegime()
{
   double spreadPips=(tick.ask-tick.bid)/PipSize();
   if(atrPips>Grid_BasePips*2.2||spreadPips>MaxSpreadPoints*0.8){regime=REGIME_SPIKE;return;}
   double e9=GetInd(hEMA9[1],0,0),e21=GetInd(hEMA21[1],0,0);
   double emaDiff=(atrVal>0)?MathAbs(e9-e21)/atrVal:0;
   if(trendStrength<38.0&&emaDiff<0.25) regime=REGIME_SIDEWAYS;
   else if(atrPips>Grid_BasePips*1.6) regime=REGIME_VOLATILE;
   else regime=REGIME_TRENDING;
}

//+------------------------------------------------------------------+
//| BASKET MANAGEMENT                                                |
//+------------------------------------------------------------------+
void UpdateBasket()
{
   SyncState();
   basketFloat=0; double tLots=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   { ulong t=PositionGetTicket(i); if(!IsMe(t)) continue;
     basketFloat+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP)+PositionGetDouble(POSITION_COMMISSION);
     tLots+=PositionGetDouble(POSITION_VOLUME); }
   if(basketFloat>basketPeak) basketPeak=basketFloat;
   basketFloatPips=(tLots>0)?MoneyToPips(basketFloat,tLots):0;
   if(basketFloatPips>basketPeakPips) basketPeakPips=basketFloatPips;
}

void ManageBasket()
{
   if(TotalPositions()==0){ResetBasket();return;}

   if(UseBasketChaserSL)
   {
      if(!bChaser&&basketFloat>=ChaserStartMoney)
      { bChaser=true; basketChaserPeak=basketFloat;
        basketChaserSL=MathMax(ChaserLockMoney,basketFloat-MathMax(ChaserMinStepMoney,basketFloat*ChaserGivebackPct/100.0));
        bMoneyLock=true; basketLockMoney=MathMax(basketLockMoney,basketChaserSL); }

      if(bChaser)
      {
         if(basketFloat>basketChaserPeak)
         { basketChaserPeak=basketFloat;
           double dynFloor=basketChaserPeak-MathMax(ChaserMinStepMoney,basketChaserPeak*ChaserGivebackPct/100.0);
           double hardFloor=basketChaserPeak*ChaserHardLockPct/100.0;
           double newSL=MathMax(ChaserLockMoney,MathMax(dynFloor,hardFloor));
           if(newSL>basketChaserSL+ChaserMinStepMoney) basketChaserSL=newSL;
           basketLockMoney=MathMax(basketLockMoney,basketChaserSL); }
         if(basketFloat<=basketChaserSL){ LogTradePnL(basketFloat); CloseAll("CHASER_SL_HIT"); return; }
      }
   }

   if(UseMoneyLock&&basketFloat>=MoneyLockTrigger&&!bMoneyLock)
   { bMoneyLock=true; basketLockMoney=basketFloat-MoneyLockDrop; }
   if(bMoneyLock&&basketFloat<=basketLockMoney){ CloseAll("MONEY_LOCK"); return; }

   if(UseBasketTP&&basketFloat>=Basket_TPMoney){ LogTradePnL(basketFloat); CloseAll("BASKET_TP"); return; }
   if(UseBasketSL&&basketFloat<=-Basket_SLMoney){ LogTradePnL(basketFloat); CloseAll("BASKET_SL"); return; }

   double dailyDD=dayBalance-AccountInfoDouble(ACCOUNT_EQUITY);
   if(dailyDD>=dayLossLimit){ CloseAll("DAILY_LOSS"); tradingBlocked=true; blockReason="Daily loss limit"; return; }

   if(UseTechCutLoss) DoTechCutLoss();

   if(UseBasketBE&&!bBE&&basketFloatPips>=Basket_BEStartPips)
   { bBE=true; basketLockPips=MathMax(basketLockPips,Basket_BELockPips); }
   if(UseOldBasketTrail&&!bTrail&&basketFloat>=Basket_TrailStart){bTrail=true;basketPeak=basketFloat;}
   if(UseOldBasketTrail&&bTrail){ if(basketFloat>basketPeak) basketPeak=basketFloat; if(basketFloat<basketPeak-Basket_TrailStep){CloseAll("TRAIL_HIT");return;} }
   if(UseBasketBE&&bBE&&basketLockPips>0&&basketFloatPips<basketLockPips){CloseAll("BE_LOCK");return;}
}

void DoTechCutLoss()
{
   double curC=iClose(_Symbol,TF_Medium,0);
   if(CountDir(1)>0&&CountDir(-1)==0){ bool sarFlip=(GetInd(hSar[1],0,0)>curC); if(sarFlip&&smcBOS_Bear&&confirmS>=5&&ensembleBias==BIAS_BEAR) CloseSide(1,"TECH_CUT_BEAR"); }
   if(CountDir(-1)>0&&CountDir(1)==0){ bool sarFlip=(GetInd(hSar[1],0,0)<curC); if(sarFlip&&smcBOS_Bull&&confirmB>=5&&ensembleBias==BIAS_BULL) CloseSide(-1,"TECH_CUT_BULL"); }
}

void CloseAll(string reason)
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   { ulong t=PositionGetTicket(i); if(!IsMe(t)) continue; trade.PositionClose(t); }
   ResetAll(); sndZoneCount=0;
   entryLog="CLOSE ALL: "+reason+" → Reset. Lot="+DoubleToString(LotBase,2);
}

void CloseSide(int dir, string reason)
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   { ulong t=PositionGetTicket(i); if(!IsMe(t)) continue;
     int tp=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY)?1:-1;
     if(tp==dir) trade.PositionClose(t); }
   if(dir==1){buyLayers=0;lastBuyPrice=0;} else{sellLayers=0;lastSellPrice=0;}
}

void ResetBasket()
{ basketPeak=0;basketPeakPips=0;basketFloat=0;basketFloatPips=0;basketLockMoney=0;basketLockPips=0;
  bBE=false;bTrail=false;bMoneyLock=false;basketChaserSL=0;basketChaserPeak=0;bChaser=false; }

void ResetAll()
{ ResetBasket(); buyLayers=0;sellLayers=0;lastBuyPrice=0;lastSellPrice=0;recovAttempts=0; }

//+------------------------------------------------------------------+
//| EMERGENCY                                                        |
//+------------------------------------------------------------------+
bool CheckEmergency()
{
   double ml=AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
   if(ml>0&&ml<Emergency_MarginMin){ CloseAll("EMRG_MARGIN"); tradingBlocked=true; blockReason="Margin "+DoubleToString(ml,0)+"%"; return true; }
   double dl=GetDepLoad();
   if(dl>Emergency_LoadMax){ CloseAll("EMRG_LOAD"); tradingBlocked=true; blockReason="DepLoad "+DoubleToString(dl,1)+"%"; return true; }
   return false;
}

//+------------------------------------------------------------------+
//| POSITION HELPERS                                                 |
//+------------------------------------------------------------------+
bool OpenBuy(double lot, string comment)
{ if(!trade.Buy(lot,_Symbol,tick.ask,0,0,TradeComment+"_"+comment)) return false; buyLayers=CountDir(1); lastBuyPrice=tick.ask; return true; }
bool OpenSell(double lot, string comment)
{ if(!trade.Sell(lot,_Symbol,tick.bid,0,0,TradeComment+"_"+comment)) return false; sellLayers=CountDir(-1); lastSellPrice=tick.bid; return true; }
bool IsMe(ulong t){ if(!PositionSelectByTicket(t)) return false; return(PositionGetString(POSITION_SYMBOL)==_Symbol&&(int)PositionGetInteger(POSITION_MAGIC)==MagicNumber); }
int TotalPositions(){ int n=0; for(int i=PositionsTotal()-1;i>=0;i--) if(IsMe(PositionGetTicket(i))) n++; return n; }
int CountDir(int dir){ int n=0; for(int i=PositionsTotal()-1;i>=0;i--){ ulong t=PositionGetTicket(i); if(!IsMe(t)) continue; int tp=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY)?1:-1; if(tp==dir)n++; } return n; }
double GetTotalLots(){ double l=0; for(int i=PositionsTotal()-1;i>=0;i--){ ulong t=PositionGetTicket(i); if(IsMe(t)) l+=PositionGetDouble(POSITION_VOLUME); } return l; }
double GetSideProfit(int dir){ double p=0; for(int i=PositionsTotal()-1;i>=0;i--){ ulong t=PositionGetTicket(i); if(!IsMe(t)) continue; int tp=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY)?1:-1; if(tp==dir) p+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP); } return p; }
void SyncState(){ buyLayers=CountDir(1); sellLayers=CountDir(-1); lastBuyPrice=GetLatestPrice(1); lastSellPrice=GetLatestPrice(-1); }
double GetLatestPrice(int dir){ datetime lt=0; double lp=0; for(int i=PositionsTotal()-1;i>=0;i--){ ulong t=PositionGetTicket(i); if(!IsMe(t)) continue; int tp=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY)?1:-1; if(tp!=dir) continue; datetime tm=(datetime)PositionGetInteger(POSITION_TIME); if(tm>=lt){lt=tm;lp=PositionGetDouble(POSITION_PRICE_OPEN);} } return lp; }
bool TotalLotCheck(){ return(TotalPositions()<Scalp_MaxPositions&&GetTotalLots()<TotalLotCap); }

bool AdaptiveBasketGuardAllowsEntry()
{
   if(!UseAdaptiveBasketGuard) return true;
   int total=TotalPositions(); if(total<=0||total<AdaptiveGuardLayerLimit) return true;
   // [FIX V13.52] Gunakan basketFloat yang sudah diupdate, jangan panggil UpdateBasket() lagi
   if(basketFloat>=AdaptiveGuardMinProfit) return true;
   if(basketFloat<=-AdaptiveGuardMaxLoss)
   { entryLog="GUARD: hold, float="+DoubleToString(basketFloat,2)+" pos="+string(total); return false; }
   return true;
}

//+------------------------------------------------------------------+
//| LOT CALCULATION                                                  |
//+------------------------------------------------------------------+
double CalcLot(int layer, int dir)
{ double lot=UseLinearLot?(LotBase+LotLinearStep*MathMax(0,layer-1)):(LotBase*MathPow(LotMultiplier,MathMax(0,layer-1)));
  if(trendDir!=0&&dir==trendDir) lot*=LotBoostOnTrend; return MathMin(lot,LotMax); }
double NormLot(double lot)
{ double minL=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),maxL=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX),step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
  if(step<=0) return 0; lot=MathMax(minL,MathMin(maxL,lot)); lot=MathFloor(lot/step)*step; if(lot<minL) return 0;
  double totalNow=GetTotalLots(); if(totalNow+lot>TotalLotCap) lot=TotalLotCap-totalNow; return(lot<minL)?0:NormalizeDouble(lot,2); }
double CalcGridDist(int layer)
{ double base=Grid_BasePips;
  if(Grid_UseATR) base=MathMax(Grid_BasePips*0.6,MathMin(Grid_BasePips*2.5,atrPips*Grid_ATRMultiplier));
  base*=MathPow(Grid_WidenFactor,MathMax(0,layer-1)); return MathMax(Grid_MinPips,MathMin(Grid_MaxPips,base)); }

//+------------------------------------------------------------------+
//| UTILITIES                                                        |
//+------------------------------------------------------------------+
double PipSize(){ return(_Digits==3||_Digits==5)?_Point*10.0:_Point; }
double MoneyToPips(double money,double lots){ if(lots<=0) return 0; double ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE),pip=PipSize(); if(ts<=0||tv<=0) return 0; double pv=tv*(pip/ts)*lots; return(pv>0)?money/pv:0; }
double GetDDPct(){ double bal=AccountInfoDouble(ACCOUNT_BALANCE),eq=AccountInfoDouble(ACCOUNT_EQUITY); return(bal>0)?MathMax(0,(bal-eq)/bal*100.0):0; }
double GetDepLoad(){ double eq=AccountInfoDouble(ACCOUNT_EQUITY); return(eq>0)?AccountInfoDouble(ACCOUNT_MARGIN)/eq*100.0:0; }
double GetInd(int handle,int buffer=0,int shift=1){ double v[1]; if(CopyBuffer(handle,buffer,shift,1,v)!=1) return 0; return v[0]; }
bool IsNewBar(ENUM_TIMEFRAMES tf,datetime lastBar){ return(iTime(_Symbol,tf,0)!=lastBar); }
bool IsSymbolAllowed(){ string a=AllowedSymbols; StringReplace(a," ",""); if(a==""||a=="*") return true; return(StringFind(","+a+",",","+_Symbol+",")>=0); }
void CheckDaily(){ datetime today=iTime(_Symbol,PERIOD_D1,0); if(today!=dayStart) ResetDaily(); if(tradingBlocked&&(blockReason=="Daily loss limit"||blockReason=="Daily profit limit")&&today!=dayStart){tradingBlocked=false;blockReason="";} }
void ResetDaily(){ dayBalance=AccountInfoDouble(ACCOUNT_BALANCE); dayLossLimit=dayBalance*Daily_MaxLossPct/100.0; dayProfitLimit=dayBalance*Daily_ProfitTargetPct/100.0; dayStart=iTime(_Symbol,PERIOD_D1,0); }
void LogTradePnL(double pnl){ recentTradePnL[recentTradeCount%10]=pnl; recentTradeCount++; }
string DirStr(int d){ return(d==1)?"BUY":((d==-1)?"SELL":"NEUT"); }
string BiasStr(){ return(ensembleBias==BIAS_BULL)?"BULL":((ensembleBias==BIAS_BEAR)?"BEAR":"NEUT"); }
string RegimeStr(){ switch(regime){case REGIME_SIDEWAYS:return"SIDE";case REGIME_VOLATILE:return"VOLA";case REGIME_SPIKE:return"SPIKE";default:return"TREND";} }
string ForceStr(){ switch(lastForceReason){case FORCE_TECHNICAL:return"TECH";case FORCE_INDICATOR:return"IND";case FORCE_TREND:return"TREND";case FORCE_ALL:return"ALL";default:return"NONE";} }

//+------------------------------------------------------------------+
//| PANEL UI                                                         |
//+------------------------------------------------------------------+
void DrawPanel()
{
   if(!ShowPanel) return;

   MakeBox("KSV13_bg",10,30,460,480,C'8,8,14',C'40,40,55');
   MakeBox("KSV13_hdr",10,30,460,26,C'10,50,100',C'10,50,100');
   MakeLbl("KSV13_ttl",16,37,"★ KING SCALPER V13.52 | 24/7 + NEWS FILTER",clrWhite,9,"Arial Bold");

   color stC=tradingBlocked?clrTomato:clrLimeGreen;
   MakeLbl("KSV13_st",16,60,tradingBlocked?("⛔ BLOCKED: "+blockReason):("✅ ACTIVE | "+engineLog),stC,9,"Consolas");

   // News & Session status
   color newsC=newsBlocked?clrTomato:(sessionBlocked?clrOrange:clrLimeGreen);
   string newsStr=newsBlocked?("📰 "+newsBlockInfo):
                  (sessionBlocked?("🕐 SESSION BLOCK: "+sessionInfo):
                  ("✅ News:OK | "+sessionInfo));
   MakeLbl("KSV13_nw",16,73,newsStr,newsC,9,"Consolas");

   color forceC=(lastForceReason==FORCE_ALL)?clrGold:(lastForceReason!=FORCE_NONE)?clrLimeGreen:clrGray;
   string forceDir=forceEntryBull?"BULL":(forceEntryBear?"BEAR":"NONE");
   MakeLbl("KSV13_fe",16,86,"FORCE:["+ForceStr()+"] Dir="+forceDir+" | "+forceTriggerLog,forceC,9,"Consolas");

   color biasC=(ensembleBias==BIAS_BULL)?clrLimeGreen:((ensembleBias==BIAS_BEAR)?clrTomato:clrGold);
   MakeLbl("KSV13_eb",16,99,"ENSEMBLE:"+BiasStr()+" "+DoubleToString(ensembleConfidence*100,0)+"% | Regime:"+RegimeStr()+" | Trend:"+DirStr(trendDir)+DoubleToString(trendStrength,0)+"%",biasC,9,"Consolas");

   color sndC=(sndDemandActive||sndSupplyActive)?clrGold:clrGray;
   MakeLbl("KSV13_snd",16,112,"SND: Demand="+(sndDemandActive?("✓ "+DoubleToString(sndDemandBot,1)+"-"+DoubleToString(sndDemandTop,1)):"✗")+" | Supply="+(sndSupplyActive?("✓ "+DoubleToString(sndSupplyBot,1)+"-"+DoubleToString(sndSupplyTop,1)):"✗")+" ["+string(sndZoneCount)+"zn]",sndC,8,"Consolas");

   color snrC=(snrNearSupport||snrNearResist)?clrGold:clrGray;
   MakeLbl("KSV13_snr",16,124,"SNR: Sup="+(snrNearSupport?("✓@"+DoubleToString(snrNearestSup,1)):"✗")+" | Res="+(snrNearResist?("✓@"+DoubleToString(snrNearestRes,1)):"✗")+" [S:"+string(snrSupportCount)+" R:"+string(snrResistCount)+"]",snrC,8,"Consolas");

   string smcTxt="SMC: BOS"+(smcBOS_Bull?"▲":"")+(smcBOS_Bear?"▼":"")+" CHoCH"+(smcCHoCH_Bull?"▲":"")+(smcCHoCH_Bear?"▼":"")+" OB"+(smcOB_Bull?"▲":"")+(smcOB_Bear?"▼":"")+" FVG"+(smcFVG_Bull?"▲":"")+(smcFVG_Bear?"▼":"")+" SWEEP"+(smcSweep_Bull?"▲":"")+(smcSweep_Bear?"▼":"");
   bool smcActive=smcBOS_Bull||smcBOS_Bear||smcCHoCH_Bull||smcCHoCH_Bear||smcOB_Bull||smcOB_Bear||smcFVG_Bull||smcFVG_Bear||smcSweep_Bull||smcSweep_Bear;
   MakeLbl("KSV13_smc",16,136,smcTxt,smcActive?clrLightSkyBlue:clrGray,8,"Consolas");

   MakeLbl("KSV13_sp1",16,148,"──────────────────────────────────────────────",C'40,40,55',8,"Consolas");
   MakeLbl("KSV13_cf",16,158,"CONF: BUY="+string(confirmB)+"/9 Sc="+string(scoreB)+" | SELL="+string(confirmS)+"/9 Sc="+string(scoreS)+" | Min="+string(Force_MinEntryScore),clrLightSkyBlue,9,"Consolas");

   string grpB="GRP-B: SAR"+(grp_SAR_B?"✓":"✗")+" EMA"+(grp_EMA_B?"✓":"✗")+" MACD"+(grp_MACD_B?"✓":"✗")+" RSI"+(grp_RSI_B?"✓":"✗")+" MOM"+(grp_MOM_B?"✓":"✗");
   string grpS="GRP-S: SAR"+(grp_SAR_S?"✓":"✗")+" EMA"+(grp_EMA_S?"✓":"✗")+" MACD"+(grp_MACD_S?"✓":"✗")+" RSI"+(grp_RSI_S?"✓":"✗")+" MOM"+(grp_MOM_S?"✓":"✗");
   MakeLbl("KSV13_gb",16,171,grpB,clrLimeGreen,8,"Consolas");
   MakeLbl("KSV13_gs",16,183,grpS,clrTomato,8,"Consolas");

   string ext2B="EXT-B: ICHI"+(grp_ICHI_B?"✓":"✗")+" FIBO"+(grp_FIBO_B?"✓":"✗")+" OB"+(grp_OB_B?"✓":"✗")+" BB"+(grp_BB_B?"✓":"✗");
   string ext2S="EXT-S: ICHI"+(grp_ICHI_S?"✓":"✗")+" FIBO"+(grp_FIBO_S?"✓":"✗")+" OB"+(grp_OB_S?"✓":"✗")+" BB"+(grp_BB_S?"✓":"✗");
   MakeLbl("KSV13_g2b",16,195,ext2B,clrLimeGreen,8,"Consolas");
   MakeLbl("KSV13_g2s",16,207,ext2S,clrTomato,8,"Consolas");

   MakeLbl("KSV13_sp2",16,219,"──────────────────────────────────────────────",C'40,40,55',8,"Consolas");
   MakeLbl("KSV13_ih",16,229,"IND  [ M1  / M5  / M15 / H1  ]",clrGold,9,"Consolas");
   MakeLbl("KSV13_i1",16,242,"> SAR:["+stSAR[0]+"/"+stSAR[1]+"/"+stSAR[2]+"/"+stSAR[3]+"]  MACD:["+stMACD[0]+"/"+stMACD[1]+"/"+stMACD[2]+"/"+stMACD[3]+"]",clrWhite,9,"Consolas");
   MakeLbl("KSV13_i2",16,255,"> RSI:["+stRSI[0]+"/"+stRSI[1]+"/"+stRSI[2]+"/"+stRSI[3]+"]  MOM:["+stMOM[0]+"/"+stMOM[1]+"/"+stMOM[2]+"/"+stMOM[3]+"]",clrWhite,9,"Consolas");
   MakeLbl("KSV13_i3",16,268,"> ICH:["+stIchi[0]+"/"+stIchi[1]+"/"+stIchi[2]+"/"+stIchi[3]+"]  Fibo:"+DoubleToString(fiboLevel618,1)+"/"+DoubleToString(fiboLevel500,1),clrWhite,9,"Consolas");

   MakeLbl("KSV13_sp3",16,281,"──────────────────────────────────────────────",C'40,40,55',8,"Consolas");
   MakeLbl("KSV13_en",16,291,"Entry: "+entryLog,clrWhiteSmoke,8,"Consolas");
   MakeLbl("KSV13_ps",16,304,"POS:  BUY="+string(buyLayers)+" SELL="+string(sellLayers)+" Total="+string(TotalPositions())+"/"+string(Scalp_MaxPositions)+"  Lots="+DoubleToString(GetTotalLots(),2),clrWhite,9,"Consolas");

   double bpl=basketFloat;
   color plC=(bpl>0)?clrLimeGreen:((bpl<0)?clrTomato:clrWhite);
   MakeLbl("KSV13_pl",16,317,"P/L:  $"+DoubleToString(bpl,2)+" | Peak:$"+DoubleToString(basketPeak,2)+" | "+DoubleToString(basketFloatPips,1)+"p",plC,9,"Consolas");

   MakeLbl("KSV13_mg",16,330,"Chaser:"+(bChaser?"ON":"OFF")+" SL:$"+DoubleToString(basketChaserSL,2)+" Peak:$"+DoubleToString(basketChaserPeak,2)+" Lock:"+(bMoneyLock?"ON":"OFF"),clrLightSkyBlue,9,"Consolas");

   double dd=GetDDPct();
   color ddC=(dd>20)?clrTomato:((dd>10)?clrGold:clrLimeGreen);
   MakeLbl("KSV13_dd",16,343,"DD:   "+DoubleToString(dd,1)+"% | ATR:"+DoubleToString(atrPips,1)+"p | Recov:"+string(recovAttempts)+"/"+string(Recov_MaxAttempts),ddC,9,"Consolas");

   MakeLbl("KSV13_sp4",16,356,"──────────────────────────────────────────────",C'40,40,55',8,"Consolas");
   MakeLbl("KSV13_ba",16,366,"Bal:$"+DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)+"  Eq:$"+DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY),2)+"  ML:"+DoubleToString(AccountInfoDouble(ACCOUNT_MARGIN_LEVEL),0)+"%",clrWhite,9,"Consolas");
   MakeLbl("KSV13_sp",16,379,"Sprd:"+DoubleToString((tick.ask-tick.bid)/PipSize(),1)+"p | ATR:"+DoubleToString(atrPips,1)+"p | Grid:"+DoubleToString(CalcGridDist(MathMax(buyLayers,sellLayers)),1)+"p",clrLightGray,9,"Consolas");
   MakeLbl("KSV13_fb",16,392,"Fibo: 0.382="+DoubleToString(fiboLevel382,1)+" 0.5="+DoubleToString(fiboLevel500,1)+" 0.618="+DoubleToString(fiboLevel618,1)+" 0.786="+DoubleToString(fiboLevel786,1),clrGold,8,"Consolas");
   MakeLbl("KSV13_vi",16,405,"Chaser $"+DoubleToString(ChaserStartMoney,0)+"→lock $"+DoubleToString(ChaserLockMoney,0)+" giveback="+DoubleToString(ChaserGivebackPct,0)+"% | BasketSL=$"+DoubleToString(Basket_SLMoney,0),clrSilver,8,"Consolas");
   MakeLbl("KSV13_lr",16,418,"LotBase="+DoubleToString(LotBase,2)+" Mult="+DoubleToString(LotMultiplier,1)+"x Max="+DoubleToString(LotMax,0)+" Cap="+DoubleToString(TotalLotCap,0),clrSilver,8,"Consolas");
   MakeLbl("KSV13_tm",16,431,TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS)+" | V13.52",clrDarkGray,8,"Consolas");
}

void MakeBox(string n,int x,int y,int w,int h,color bg,color bd)
{ if(ObjectFind(0,n)<0) ObjectCreate(0,n,OBJ_RECTANGLE_LABEL,0,0,0);
  ObjectSetInteger(0,n,OBJPROP_CORNER,0);ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
  ObjectSetInteger(0,n,OBJPROP_XSIZE,w);ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
  ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);ObjectSetInteger(0,n,OBJPROP_BORDER_TYPE,BORDER_FLAT);
  ObjectSetInteger(0,n,OBJPROP_COLOR,bd);ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);ObjectSetInteger(0,n,OBJPROP_BACK,true); }

void MakeLbl(string n,int x,int y,string txt,color clr,int fs,string font)
{ if(ObjectFind(0,n)<0) ObjectCreate(0,n,OBJ_LABEL,0,0,0);
  ObjectSetInteger(0,n,OBJPROP_CORNER,0);ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
  ObjectSetString(0,n,OBJPROP_TEXT,txt);ObjectSetString(0,n,OBJPROP_FONT,font);
  ObjectSetInteger(0,n,OBJPROP_FONTSIZE,fs);ObjectSetInteger(0,n,OBJPROP_COLOR,clr);ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false); }

//+------------------------------------------------------------------+
//| END KingScalper_V13.52                                           |
//+------------------------------------------------------------------+
