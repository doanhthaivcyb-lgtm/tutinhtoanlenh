//+------------------------------------------------------------------+
//| TuTinhToanLenh.mq5                                               |
//| Panel tinh so lenh theo gioi han lo va dat lenh cho tren MT5     |
//|                                                                    |
//| Cach dung: copy file vao MQL5/Experts, bien dich trong MetaEditor,|
//| gan EA len chart XAUUSD, bat Algo Trading. Moi thong so giao dich|
//| sua truc tiep tren panel, khong can vao Input.                    |
//|                                                                    |
//| Nguyen tac tinh: sinh cac gia ung vien trong vung [gia thap,      |
//| gia cao] theo buoc gia, tinh lo tung gia neu cham SL, sap xep     |
//| theo lo tang dan, lay lan luot cho den khi tong lo vua gioi han.  |
//| Vi du: SELL 3781-3771, SL 3787, lot 0.1, gioi han 1000 USD       |
//| -> 9 lenh: 3781..3773, lo du kien 900 USD. Lot 0.3 -> 4 lenh.    |
//|                                                                    |
//| v1.01: PlaceOrders dung mang gia cuc bo + MqlTradeRequest truc    |
//| tiep, chan trung gia, ghi log TTL PLACE tung gia va doc lai so    |
//| muc gia khac nhau sau khi dat. Duong HLINE doc/ghi gia dung       |
//| modifier 0.                                                        |
//| v1.02: cho phep dat them khi da co lenh cua tool; chi bo qua      |
//| gia da co lenh cho cua tool o cung muc gia va cung loai lenh.     |
//| v1.03: them sua SL/TP cho tat ca lenh da mo (vi the, tuy chon     |
//| them lenh cho), hien tinh loi/lai neu cham SL/TP moi. 0 = giu    |
//| nguyen SL/TP cu cua tung lenh.                                    |
//|                                                                    |
//| CHUA BIEN DICH / CHUA TEST TREN MT5 THAT. Chi test tren DEMO      |
//| truoc khi dung tien that. Xem README.md.                           |
//+------------------------------------------------------------------+
#property copyright "TuTinhToanLenh"
#property version   "1.03"
#property description "Panel tinh so lenh theo gioi han lo, dat lenh cho tren MT5"

#include <Trade\Trade.mqh>

//--- Chi cac thong so ky thuat moi nam trong Input. Thong so giao dich nam tren panel.
input long   InpMagic      = 20261207; // Magic number rieng cua tool
input int    InpPanelX     = 12;       // Panel: cach le trai (pixel)
input int    InpPanelY     = 25;       // Panel: cach le tren (pixel)
input color  InpPanelColor = C'30,34,48'; // Mau nen panel

CTrade trade;

//--- Trang thai giao dich (sua tren panel, khong sua trong Input)
int    g_dir       = -1;      // -1 = SELL, +1 = BUY. Mac dinh SELL theo vi du.
double g_priceHigh = 3781.0;  // Gia cao nhat trong vung
double g_priceLow  = 3771.0;  // Gia thap nhat trong vung
double g_step      = 1.0;     // Buoc gia giua cac lenh
double g_lot       = 0.10;    // Lot co dinh moi lenh
double g_sl        = 3787.0;  // SL chung
double g_tp        = 0.0;     // TP chung (0 = khong dung TP)
bool   g_tpOn      = false;   // Bat/tat TP
double g_maxLoss   = 1000.0;  // Gioi han lo toi da (USD)

//--- Sua SL/TP cho lenh da mo (0 = giu nguyen SL/TP cu cua tung lenh)
double g_newSL      = 0.0;
double g_newTP      = 0.0;
int    g_editScope  = 0;      // 0 = chi vi the dang mo, 1 = vi the + lenh cho

//--- Ket qua tinh toan
double g_calcPrices[];
int    g_calcCount    = 0;
double g_calcLoss     = 0.0;
double g_calcAvg      = 0.0;
double g_calcTotalLot = 0.0;
string g_status       = "Chua tinh.";

//--- Ten doi tuong tren chart
const string PFX = "TTL_";
const string O_BG       = "TTL_BG";
const string O_TITLE    = "TTL_TITLE";
const string O_BTN_BUY  = "TTL_BTN_BUY";
const string O_BTN_SELL = "TTL_BTN_SELL";
const string O_EDT_HIGH = "TTL_EDT_HIGH";
const string O_EDT_LOW  = "TTL_EDT_LOW";
const string O_EDT_STEP = "TTL_EDT_STEP";
const string O_EDT_LOT  = "TTL_EDT_LOT";
const string O_EDT_SL   = "TTL_EDT_SL";
const string O_EDT_TP   = "TTL_EDT_TP";
const string O_EDT_MAX  = "TTL_EDT_MAX";
const string O_BTN_LOTM = "TTL_BTN_LOTM";
const string O_BTN_LOTP = "TTL_BTN_LOTP";
const string O_BTN_SLM  = "TTL_BTN_SLM";
const string O_BTN_SLP  = "TTL_BTN_SLP";
const string O_BTN_TP   = "TTL_BTN_TP";
const string O_BTN_CALC = "TTL_BTN_CALC";
const string O_BTN_PLACE= "TTL_BTN_PLACE";
const string O_BTN_CANCEL="TTL_BTN_CANCEL";
const string O_BTN_CLOSE= "TTL_BTN_CLOSE";
const string O_BTN_P1   = "TTL_BTN_P1";
const string O_BTN_P2   = "TTL_BTN_P2";
const string O_EDT_NEWSL= "TTL_EDT_NEWSL";
const string O_EDT_NEWTP= "TTL_EDT_NEWTP";
const string O_BTN_SCOPE= "TTL_BTN_SCOPE";
const string O_BTN_APPLY= "TTL_BTN_APPLY";
const string O_LBL_EDIT_SL = "TTL_LBL_EDIT_SL";
const string O_LBL_EDIT_TP = "TTL_LBL_EDIT_TP";
const string O_LBL_INFO1= "TTL_LBL_INFO1";
const string O_LBL_INFO2= "TTL_LBL_INFO2";
const string O_LBL_PREV = "TTL_LBL_PREV";
const string O_LBL_STAT = "TTL_LBL_STAT";
const string O_LBL_LIVE = "TTL_LBL_LIVE";
const string O_LBL_OPEN = "TTL_LBL_OPEN";
const string O_LINE_HIGH= "TTL_LINE_HIGH";
const string O_LINE_LOW = "TTL_LINE_LOW";
const string O_LINE_SL  = "TTL_LINE_SL";
const string O_LINE_TP  = "TTL_LINE_TP";

//+------------------------------------------------------------------+
//| Tien ich                                                         |
//+------------------------------------------------------------------+
double NormPrice(double p) { return NormalizeDouble(p, _Digits); }

double NormLot(double lot)
{
   double vmin  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double vmax  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double vstep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(vmin <= 0)  vmin  = 0.01;
   if(vmax <= 0)  vmax  = 100.0;
   if(vstep <= 0) vstep = 0.01;
   if(lot < vmin) lot = vmin;
   if(lot > vmax) lot = vmax;
   lot = MathFloor(lot / vstep + 0.5) * vstep;
   return NormalizeDouble(lot, 2);
}

// Lo (USD) cua 1 lenh neu gia cham SL. Dung tick value/size de dung cho nhieu symbol.
double LossForPrice(double price)
{
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0) tickSize = _Point;
   if(tickValue <= 0)
   {
      double contract = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_CONTRACT_SIZE);
      tickValue = contract * tickSize;
   }
   if(tickValue <= 0) tickValue = 1.0;
   return MathAbs(g_sl - price) / tickSize * tickValue * g_lot;
}

// Loi/lai (USD) neu gia cham muc target, voi huong dir (+1 BUY, -1 SELL).
// Am = lo, duong = lai. Dung cho ca vi the va lenh cho (gia vao = gia mo / gia dat).
double ProfitAtTarget(double entry, int dir, double volume, double target)
{
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0) tickSize = _Point;
   if(tickValue <= 0)
   {
      double contract = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_CONTRACT_SIZE);
      tickValue = contract * tickSize;
   }
   if(tickValue <= 0) tickValue = 1.0;
   return (target - entry) * dir / tickSize * tickValue * volume;
}

string MoneyStr(double v) { return StringFormat("%.2f", v); }

// Khai bao truoc vi RecalcAndRefresh goi CalcEditPL duoc dinh nghia o duoi.
void CalcEditPL();
void ApplyEditSLTP();

//+------------------------------------------------------------------+
//| Tao / cap nhat doi tuong chart                                   |
//+------------------------------------------------------------------+
void DeleteAllObjects()
{
   for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--)
   {
      string name = ObjectName(0, i, 0, -1);
      if(StringFind(name, PFX) == 0)
         ObjectDelete(0, name);
   }
}

bool MakeRectLabel(const string name, int x, int y, int w, int h, color bg)
{
   if(!ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0)) return false;
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, name, OBJPROP_COLOR, C'70,78,96');
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   return true;
}

bool MakeLabel(const string name, int x, int y, const string text, color clr, int size = 9)
{
   if(!ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0)) return false;
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetString(0, name, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   return true;
}

bool MakeEdit(const string name, int x, int y, int w, int h, const string text)
{
   if(!ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0)) return false;
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrBlack);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, clrWhite);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
   ObjectSetString(0, name, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, name, OBJPROP_ALIGN, ALIGN_CENTER);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'120,130,150');
   return true;
}

bool MakeButton(const string name, int x, int y, int w, int h, const string text, color bg, color fg)
{
   if(!ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0)) return false;
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, fg);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
   ObjectSetString(0, name, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'120,130,150');
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   return true;
}

void SetLabelText(const string name, const string text)
{
   if(ObjectFind(0, name) >= 0)
      ObjectSetString(0, name, OBJPROP_TEXT, text);
}

void SetEditText(const string name, const string text)
{
   if(ObjectFind(0, name) >= 0)
      ObjectSetString(0, name, OBJPROP_TEXT, text);
}

double GetEditDouble(const string name, double fallback)
{
   if(ObjectFind(0, name) < 0) return fallback;
   string s = ObjectGetString(0, name, OBJPROP_TEXT);
   double v = StringToDouble(s);
   if(v == 0 && s != "0" && s != "0.0" && s != "0.00") return fallback;
   return v;
}

void SetButtonColor(const string name, color bg, color fg)
{
   if(ObjectFind(0, name) < 0) return;
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, fg);
}

bool MakeHLine(const string name, double price, color clr, int style, int width, const string label)
{
   if(ObjectFind(0, name) >= 0)
   {
      ObjectSetDouble(0, name, OBJPROP_PRICE, 0, NormPrice(price));
      return true;
   }
   if(!ObjectCreate(0, name, OBJ_HLINE, 0, 0, NormPrice(price))) return false;
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE, style);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
   ObjectSetString(0, name, OBJPROP_TEXT, label);
   return true;
}

//+------------------------------------------------------------------+
//| Doc gia tri tu panel ve bien toan cuc                            |
//+------------------------------------------------------------------+
void ReadEdits()
{
   double hi  = GetEditDouble(O_EDT_HIGH, g_priceHigh);
   double lo  = GetEditDouble(O_EDT_LOW, g_priceLow);
   double st  = GetEditDouble(O_EDT_STEP, g_step);
   double lt  = GetEditDouble(O_EDT_LOT, g_lot);
   double sl  = GetEditDouble(O_EDT_SL, g_sl);
   double tp  = GetEditDouble(O_EDT_TP, g_tp);
   double mx  = GetEditDouble(O_EDT_MAX, g_maxLoss);
   double nsl = GetEditDouble(O_EDT_NEWSL, g_newSL);
   double ntp = GetEditDouble(O_EDT_NEWTP, g_newTP);

   if(hi > 0) g_priceHigh = NormPrice(hi);
   if(lo > 0) g_priceLow  = NormPrice(lo);
   if(g_priceLow > g_priceHigh)
   {
      double tmp = g_priceLow; g_priceLow = g_priceHigh; g_priceHigh = tmp;
   }
   if(st > 0)  g_step = st;
   if(lt > 0)  g_lot = NormLot(lt);
   if(sl > 0)  g_sl = NormPrice(sl);
   if(tp >= 0) g_tp = NormPrice(tp);
   if(mx > 0)  g_maxLoss = mx;
   if(nsl >= 0) g_newSL = (nsl > 0 ? NormPrice(nsl) : 0.0);
   if(ntp >= 0) g_newTP = (ntp > 0 ? NormPrice(ntp) : 0.0);
}

void RefreshEdits()
{
   SetEditText(O_EDT_HIGH, DoubleToString(g_priceHigh, _Digits));
   SetEditText(O_EDT_LOW,  DoubleToString(g_priceLow, _Digits));
   SetEditText(O_EDT_STEP, DoubleToString(g_step, 2));
   SetEditText(O_EDT_LOT,  DoubleToString(g_lot, 2));
   SetEditText(O_EDT_SL,   DoubleToString(g_sl, _Digits));
   SetEditText(O_EDT_TP,   DoubleToString(g_tp, _Digits));
   SetEditText(O_EDT_MAX,  DoubleToString(g_maxLoss, 0));
   SetEditText(O_EDT_NEWSL, DoubleToString(g_newSL, _Digits));
   SetEditText(O_EDT_NEWTP, DoubleToString(g_newTP, _Digits));
   SetButtonColor(O_BTN_BUY,  g_dir > 0 ? C'0,150,80' : C'90,95,110', clrWhite);
   SetButtonColor(O_BTN_SELL, g_dir < 0 ? C'200,50,50' : C'90,95,110', clrWhite);
   SetLabelText(O_BTN_TP, g_tpOn ? "TP: BAT" : "TP: TAT");
   SetLabelText(O_BTN_SCOPE, g_editScope == 0 ? "Pham vi: VI THE" : "Pham vi: VI THE + CHO");
}

//+------------------------------------------------------------------+
//| Duong keo tha tren chart: vung vao lenh, SL, TP                  |
//+------------------------------------------------------------------+
void CreateLines()
{
   MakeHLine(O_LINE_HIGH, g_priceHigh, clrDodgerBlue, STYLE_DASH, 1, "Gia cao");
   MakeHLine(O_LINE_LOW,  g_priceLow,  clrDodgerBlue, STYLE_DASH, 1, "Gia thap");
   MakeHLine(O_LINE_SL,   g_sl,        clrRed,        STYLE_SOLID, 1, "SL");
   if(g_tpOn && g_tp > 0)
      MakeHLine(O_LINE_TP, g_tp, clrLimeGreen, STYLE_SOLID, 1, "TP");
   else if(ObjectFind(0, O_LINE_TP) >= 0)
      ObjectDelete(0, O_LINE_TP);
}

void UpdateLines()
{
   if(ObjectFind(0, O_LINE_HIGH) >= 0) ObjectSetDouble(0, O_LINE_HIGH, OBJPROP_PRICE, 0, NormPrice(g_priceHigh));
   if(ObjectFind(0, O_LINE_LOW)  >= 0) ObjectSetDouble(0, O_LINE_LOW,  OBJPROP_PRICE, 0, NormPrice(g_priceLow));
   if(ObjectFind(0, O_LINE_SL)   >= 0) ObjectSetDouble(0, O_LINE_SL,   OBJPROP_PRICE, 0, NormPrice(g_sl));
   if(g_tpOn && g_tp > 0)
   {
      if(ObjectFind(0, O_LINE_TP) < 0) MakeHLine(O_LINE_TP, g_tp, clrLimeGreen, STYLE_SOLID, 1, "TP");
      else ObjectSetDouble(0, O_LINE_TP, OBJPROP_PRICE, 0, NormPrice(g_tp));
   }
   else if(ObjectFind(0, O_LINE_TP) >= 0)
      ObjectDelete(0, O_LINE_TP);
}

double LinePrice(const string name)
{
   if(ObjectFind(0, name) < 0) return 0;
   return ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
}

//+------------------------------------------------------------------+
//| Tinh toan: chon gia theo lo tang dan, dung khi vuot gioi han     |
//+------------------------------------------------------------------+
void Recalc()
{
   g_calcCount = 0;
   ArrayResize(g_calcPrices, 0);
   g_calcLoss = 0; g_calcAvg = 0; g_calcTotalLot = 0;

   if(g_step <= 0) { g_status = "Buoc gia phai > 0."; return; }
   if(g_lot <= 0)  { g_status = "Lot phai > 0."; return; }

   // Kiem tra huong SL
   if(g_dir < 0 && g_sl <= g_priceHigh)
   {
      g_status = "SELL: SL phai > gia cao nhat.";
      return;
   }
   if(g_dir > 0 && g_sl >= g_priceLow)
   {
      g_status = "BUY: SL phai < gia thap nhat.";
      return;
   }
   if(g_tpOn && g_tp > 0)
   {
      if(g_dir < 0 && g_tp >= g_priceLow)  { g_status = "SELL: TP phai < gia thap nhat."; return; }
      if(g_dir > 0 && g_tp <= g_priceHigh) { g_status = "BUY: TP phai > gia cao nhat."; return; }
   }

   int cnt = (int)MathFloor((g_priceHigh - g_priceLow) / g_step + 1e-9) + 1;
   if(cnt < 1) cnt = 1;
   if(cnt > 200) cnt = 200;

   double candP[];
   double candL[];
   ArrayResize(candP, cnt);
   ArrayResize(candL, cnt);
   for(int i = 0; i < cnt; i++)
   {
      candP[i] = NormPrice(g_priceLow + i * g_step);
      candL[i] = LossForPrice(candP[i]);
   }
   // Sap xep theo lo tang dan (bubble sort, cnt <= 200)
   for(int i = 0; i < cnt - 1; i++)
      for(int j = 0; j < cnt - 1 - i; j++)
         if(candL[j] > candL[j + 1])
         {
            double tp = candP[j]; candP[j] = candP[j + 1]; candP[j + 1] = tp;
            double tl = candL[j]; candL[j] = candL[j + 1]; candL[j + 1] = tl;
         }

   double cum = 0, sumP = 0;
   int kept = 0;
   ArrayResize(g_calcPrices, cnt);
   for(int i = 0; i < cnt; i++)
   {
      if(cum + candL[i] <= g_maxLoss + 1e-6)
      {
         cum += candL[i];
         sumP += candP[i];
         g_calcPrices[kept] = candP[i];
         kept++;
      }
      else break; // da sap xep tang dan nen cac gia sau chi lo hon
   }
   g_calcCount = kept;
   ArrayResize(g_calcPrices, kept);
   g_calcLoss = cum;
   g_calcAvg = (kept > 0) ? sumP / kept : 0;
   g_calcTotalLot = kept * g_lot;
   if(kept == 0)
      g_status = "Khong co lenh nao vua gioi han lo.";
   else if(kept < cnt)
      g_status = "OK. 1 so gia bi loai vi vuot gioi han lo.";
   else
      g_status = "OK. Tat ca gia trong vung deu vua gioi han lo.";
}

void UpdateCalcLabels()
{
   SetLabelText(O_LBL_INFO1, StringFormat("So lenh: %d  |  Tong lot: %.2f", g_calcCount, g_calcTotalLot));
   SetLabelText(O_LBL_INFO2, StringFormat("Lo du kien: %s USD  |  Gia TB: %s",
                                          MoneyStr(g_calcLoss),
                                          g_calcCount > 0 ? DoubleToString(g_calcAvg, _Digits) : "-"));
   string prev = "Gia dat: ";
   if(g_calcCount == 0) prev += "-";
   else
   {
      for(int i = 0; i < g_calcCount; i++)
      {
         if(i > 0) prev += ", ";
         prev += DoubleToString(g_calcPrices[i], _Digits);
      }
   }
   SetLabelText(O_LBL_PREV, prev);
   SetLabelText(O_LBL_STAT, g_status);
}

void RecalcAndRefresh()
{
   ReadEdits();
   Recalc();
   RefreshEdits();
   UpdateCalcLabels();
   CalcEditPL();
   UpdateLines();
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Tao panel                                                         |
//+------------------------------------------------------------------+
void CreatePanel()
{
   int X = InpPanelX, Y = InpPanelY, W = 300;
   int xL = X + 10, xE = X + 110, wE = 180;
   int y = Y + 8;

   MakeRectLabel(O_BG, X, Y, W, 625, InpPanelColor);
   MakeLabel(O_TITLE, xL, y, "TINH TOAN LENH - DAT LENH CHO", clrWhite, 10);
   y += 26;
   MakeButton(O_BTN_BUY,  xL, y, 135, 24, "BUY",  C'90,95,110', clrWhite);
   MakeButton(O_BTN_SELL, xL + 145, y, 135, 24, "SELL", C'200,50,50', clrWhite);
   y += 30;
   MakeLabel("TTL_LBL_HIGH", xL, y + 3, "Gia cao:", clrWhite);
   MakeEdit(O_EDT_HIGH, xE, y, wE, 22, DoubleToString(g_priceHigh, _Digits));
   y += 26;
   MakeLabel("TTL_LBL_LOW", xL, y + 3, "Gia thap:", clrWhite);
   MakeEdit(O_EDT_LOW, xE, y, wE, 22, DoubleToString(g_priceLow, _Digits));
   y += 26;
   MakeLabel("TTL_LBL_STEP", xL, y + 3, "Buoc gia:", clrWhite);
   MakeEdit(O_EDT_STEP, xE, y, wE, 22, DoubleToString(g_step, 2));
   y += 26;
   MakeLabel("TTL_LBL_LOT", xL, y + 3, "Lot / lenh:", clrWhite);
   MakeEdit(O_EDT_LOT, xE, y, wE, 22, DoubleToString(g_lot, 2));
   y += 26;
   MakeButton(O_BTN_LOTM, xL, y, 65, 22, "Lot -", C'70,78,96', clrWhite);
   MakeButton(O_BTN_LOTP, xL + 70, y, 65, 22, "Lot +", C'70,78,96', clrWhite);
   MakeButton(O_BTN_SLM,  xL + 140, y, 65, 22, "SL -1", C'70,78,96', clrWhite);
   MakeButton(O_BTN_SLP,  xL + 210, y, 65, 22, "SL +1", C'70,78,96', clrWhite);
   y += 28;
   MakeLabel("TTL_LBL_SL", xL, y + 3, "SL chung:", clrRed);
   MakeEdit(O_EDT_SL, xE, y, wE, 22, DoubleToString(g_sl, _Digits));
   y += 26;
   MakeButton(O_BTN_TP, xL, y, 70, 22, "TP: TAT", C'70,78,96', clrWhite);
   MakeEdit(O_EDT_TP, xL + 80, y, 200, 22, DoubleToString(g_tp, _Digits));
   y += 26;
   MakeLabel("TTL_LBL_MAX", xL, y + 3, "Gioi han lo:", clrWhite);
   MakeEdit(O_EDT_MAX, xE, y, wE, 22, DoubleToString(g_maxLoss, 0));
   y += 30;
   MakeLabel(O_LBL_INFO1, xL, y, "So lenh: -", clrYellow);
   y += 20;
   MakeLabel(O_LBL_INFO2, xL, y, "Lo du kien: -", clrYellow);
   y += 20;
   MakeLabel(O_LBL_PREV, xL, y, "Gia dat: -", clrWhite, 8);
   y += 26;
   MakeButton(O_BTN_CALC,  xL, y, 135, 26, "TINH LAI", C'0,110,180', clrWhite);
   MakeButton(O_BTN_PLACE, xL + 145, y, 135, 26, "DAT LENH", C'0,150,80', clrWhite);
   y += 32;
   MakeButton(O_BTN_CANCEL, xL, y, 135, 24, "HUY LENH CHO", C'150,90,0', clrWhite);
   MakeButton(O_BTN_CLOSE,  xL + 145, y, 135, 24, "DONG HET", C'150,50,50', clrWhite);
   y += 30;
   MakeButton(O_BTN_P1, xL, y, 135, 24, "Preset: 0.1 lot", C'70,78,96', clrWhite);
   MakeButton(O_BTN_P2, xL + 145, y, 135, 24, "Preset: 0.3 lot", C'70,78,96', clrWhite);
   y += 26;
   MakeLabel("TTL_LBL_EDIT", xL, y, "SUA SL/TP LENH DA MO (0 = giu nguyen)", clrWhite, 9);
   y += 20;
   MakeLabel("TTL_LBL_NEWSL", xL, y + 3, "SL moi:", clrRed);
   MakeEdit(O_EDT_NEWSL, xE, y, wE, 22, "0.00");
   y += 26;
   MakeLabel("TTL_LBL_NEWTP", xL, y + 3, "TP moi:", clrLimeGreen);
   MakeEdit(O_EDT_NEWTP, xE, y, wE, 22, "0.00");
   y += 26;
   MakeButton(O_BTN_SCOPE, xL, y, 135, 24, "Pham vi: VI THE", C'70,78,96', clrWhite);
   MakeButton(O_BTN_APPLY, xL + 145, y, 135, 24, "AP DUNG SL/TP", C'0,110,180', clrWhite);
   y += 30;
   MakeLabel(O_LBL_EDIT_SL, xL, y, "Neu cham SL: -", clrYellow, 8);
   y += 20;
   MakeLabel(O_LBL_EDIT_TP, xL, y, "Neu cham TP: -", clrYellow, 8);
   y += 26;
   MakeLabel(O_LBL_STAT, xL, y, g_status, clrYellow, 8);
   y += 20;
   MakeLabel(O_LBL_LIVE, xL, y, "Gia: -", clrWhite, 8);
   y += 18;
   MakeLabel(O_LBL_OPEN, xL, y, "Dang mo: -", clrWhite, 8);
}

//+------------------------------------------------------------------+
//| Dat / huy / dong lenh                                             |
//+------------------------------------------------------------------+
int CountOwnOrdersPositions(int &ordCount, int &posCount)
{
   ordCount = 0; posCount = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) == InpMagic &&
         OrderGetString(ORDER_SYMBOL) == _Symbol)
         ordCount++;
   }
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagic &&
         PositionGetString(POSITION_SYMBOL) == _Symbol)
         posCount++;
   }
   return ordCount + posCount;
}

void PlaceOrders()
{
   // Tinh lai 1 lan duy nhat, roi sao chep gia sang mang cuc bo.
   // Khong dung lai mang toan cuc sau buoc nay, tranh moi thay doi
   // tu panel/duong keo lam thay doi gia giua luc tinh va luc dat.
   ReadEdits();
   Recalc();
   UpdateCalcLabels();
   UpdateLines();
   ChartRedraw(0);

   if(g_calcCount == 0)
   {
      g_status = "Khong dat lenh: " + g_status;
      UpdateCalcLabels();
      return;
   }

   double prices[];
   ArrayResize(prices, g_calcCount);
   for(int i = 0; i < g_calcCount; i++)
      prices[i] = NormPrice(g_calcPrices[i]);

   // Chan trung gia: neu 2 gia tinh ra gan nhau hon 0.5 point thi dung lai,
   // thay vi dat chong len nhau o cung 1 muc gia.
   for(int i = 0; i < g_calcCount; i++)
      for(int j = i + 1; j < g_calcCount; j++)
         if(MathAbs(prices[i] - prices[j]) < _Point * 0.5)
         {
            g_status = "Gia tinh ra trung nhau. Kiem tra Buoc gia / vung gia.";
            Print("TTL DUP PRICE i=", i, " j=", j, " price=", DoubleToString(prices[i], _Digits),
                  " step=", DoubleToString(g_step, 2),
                  " high=", DoubleToString(g_priceHigh, _Digits),
                  " low=", DoubleToString(g_priceLow, _Digits));
            UpdateCalcLabels();
            return;
         }

   double pmin = prices[0], pmax = prices[0];
   for(int i = 1; i < g_calcCount; i++)
   {
      if(prices[i] < pmin) pmin = prices[i];
      if(prices[i] > pmax) pmax = prices[i];
   }
   if(g_calcCount > 1 && (pmax - pmin) < g_step * 0.5)
   {
      g_status = "Vung gia tinh ra qua hep so voi Buoc gia. Kiem tra lai.";
      Print("TTL NARROW RANGE min=", DoubleToString(pmin, _Digits),
            " max=", DoubleToString(pmax, _Digits),
            " step=", DoubleToString(g_step, 2));
      UpdateCalcLabels();
      return;
   }

   // Cho phep dat them khi da co lenh cua tool. Chi bo qua cac gia
   // da co lenh cho cua tool o cung muc gia va cung loai lenh
   // (tranh dat chong len nhau o cung 1 muc gia).
   double existP[];
   int    existT[];
   ArrayResize(existP, 0);
   ArrayResize(existT, 0);
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      int n = ArraySize(existP);
      ArrayResize(existP, n + 1);
      ArrayResize(existT, n + 1);
      existP[n] = OrderGetDouble(ORDER_PRICE_OPEN);
      existT[n] = (int)OrderGetInteger(ORDER_TYPE);
   }

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double tp  = (g_tpOn && g_tp > 0) ? NormPrice(g_tp) : 0.0;
   int ok = 0, fail = 0, skipped = 0;

   // Gui tung lenh bang MqlTradeRequest truc tiep, moi lenh 1 request moi
   // (ZeroMemory truoc moi lan gui), ghi log tung gia de kiem tra sau.
   for(int i = 0; i < g_calcCount; i++)
   {
      MqlTradeRequest request;
      MqlTradeResult  result;
      ZeroMemory(request);
      ZeroMemory(result);

      ENUM_ORDER_TYPE type;
      if(g_dir < 0)
         type = (prices[i] > ask) ? ORDER_TYPE_SELL_LIMIT : ORDER_TYPE_SELL_STOP;
      else
         type = (prices[i] < bid) ? ORDER_TYPE_BUY_LIMIT : ORDER_TYPE_BUY_STOP;

      bool already = false;
      for(int k = 0; k < ArraySize(existP); k++)
         if(existT[k] == (int)type && MathAbs(existP[k] - prices[i]) < _Point * 0.5) { already = true; break; }
      if(already)
      {
         skipped++;
         Print("TTL SKIP duplicate price=", DoubleToString(prices[i], _Digits), " type=", (int)type);
         continue;
      }

      request.action      = TRADE_ACTION_PENDING;
      request.symbol      = _Symbol;
      request.volume      = NormLot(g_lot);
      request.price       = prices[i];
      request.sl          = NormPrice(g_sl);
      request.tp          = tp;
      request.deviation   = 10;
      request.magic       = InpMagic;
      request.type        = type;
      request.type_time   = ORDER_TIME_GTC;
      request.expiration  = 0;
      request.comment     = "TuTinhToanLenh";
      uint filling = (uint)SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
      if((filling & SYMBOL_FILLING_FOK) != 0)      request.type_filling = ORDER_FILLING_FOK;
      else if((filling & SYMBOL_FILLING_IOC) != 0) request.type_filling = ORDER_FILLING_IOC;
      else                                         request.type_filling = ORDER_FILLING_RETURN;

      Print("TTL PLACE i=", i, " price=", DoubleToString(prices[i], _Digits),
            " type=", (int)type, " lot=", DoubleToString(request.volume, 2),
            " sl=", DoubleToString(request.sl, _Digits));

      bool sent = OrderSend(request, result);
      if(sent && (result.retcode == TRADE_RETCODE_DONE || result.retcode == TRADE_RETCODE_PLACED))
      {
         ok++;
         int n = ArraySize(existP);
         ArrayResize(existP, n + 1);
         ArrayResize(existT, n + 1);
         existP[n] = prices[i];
         existT[n] = (int)type;
      }
      else
      {
         fail++;
         Print("TTL PLACE FAIL i=", i, " price=", DoubleToString(prices[i], _Digits),
               " retcode=", (int)result.retcode, " comment=", result.comment);
      }
   }

   // Doc lai lenh vua dat tu terminal de xac nhan so muc gia khac nhau that su.
   int distinct = 0;
   double seen[];
   ArrayResize(seen, 0);
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      double op = OrderGetDouble(ORDER_PRICE_OPEN);
      bool dup = false;
      for(int k = 0; k < ArraySize(seen); k++)
         if(MathAbs(seen[k] - op) < _Point * 0.5) { dup = true; break; }
      if(!dup)
      {
         int n = ArraySize(seen);
         ArrayResize(seen, n + 1);
         seen[n] = op;
         distinct++;
      }
   }
   Print("TTL PLACED ok=", ok, " fail=", fail, " skipped=", skipped, " distinct_prices=", distinct,
         " min=", DoubleToString(pmin, _Digits), " max=", DoubleToString(pmax, _Digits));

   g_status = StringFormat("Da dat: %d, bo qua trung: %d, loi: %d. Gia khac nhau: %d. %s .. %s",
                           ok, skipped, fail, distinct,
                           DoubleToString(pmin, _Digits), DoubleToString(pmax, _Digits));
   UpdateCalcLabels();
   ChartRedraw(0);
}

void CancelPending()
{
   trade.SetExpertMagicNumber(InpMagic);
   int deleted = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) == InpMagic &&
         OrderGetString(ORDER_SYMBOL) == _Symbol)
         if(trade.OrderDelete(ticket)) deleted++;
   }
   g_status = StringFormat("Da huy %d lenh cho.", deleted);
   UpdateCalcLabels();
}

void CloseAll()
{
   trade.SetExpertMagicNumber(InpMagic);
   int closed = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagic &&
         PositionGetString(POSITION_SYMBOL) == _Symbol)
         if(trade.PositionClose(ticket)) closed++;
   }
   g_status = StringFormat("Da dong %d vi the.", closed);
   UpdateCalcLabels();
}

//+------------------------------------------------------------------+
//| Tinh loi/lai neu cham SL/TP moi cho lenh da mo                   |
//| SL/TP moi = 0 thi dung SL/TP cu cua tung lenh. Chi tinh lenh     |
//| co SL/TP hop huong. Lenh cho: tinh nhu gia dinh khop o gia dat    |
//| roi moi cham SL/TP.                                              |
//+------------------------------------------------------------------+
void CalcEditPL()
{
   double nsl = GetEditDouble(O_EDT_NEWSL, g_newSL);
   double ntp = GetEditDouble(O_EDT_NEWTP, g_newTP);
   if(nsl >= 0) g_newSL = (nsl > 0 ? NormPrice(nsl) : 0.0);
   if(ntp >= 0) g_newTP = (ntp > 0 ? NormPrice(ntp) : 0.0);

   double sumSL = 0, sumTP = 0;
   int cntSL = 0, cntTP = 0, skip = 0;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int dir = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1 : -1;
      double entry = PositionGetDouble(POSITION_PRICE_OPEN);
      double vol   = PositionGetDouble(POSITION_VOLUME);
      double effSL = (g_newSL > 0 ? g_newSL : PositionGetDouble(POSITION_SL));
      double effTP = (g_newTP > 0 ? g_newTP : PositionGetDouble(POSITION_TP));
      bool bad = false;
      if(effSL > 0)
      {
         if((dir > 0 && effSL < entry) || (dir < 0 && effSL > entry))
         { sumSL += ProfitAtTarget(entry, dir, vol, effSL); cntSL++; }
         else bad = true;
      }
      if(effTP > 0)
      {
         if((dir > 0 && effTP > entry) || (dir < 0 && effTP < entry))
         { sumTP += ProfitAtTarget(entry, dir, vol, effTP); cntTP++; }
         else bad = true;
      }
      if(bad) skip++;
   }

   if(g_editScope == 1)
   {
      for(int i = OrdersTotal() - 1; i >= 0; i--)
      {
         ulong ticket = OrderGetTicket(i);
         if(ticket == 0) continue;
         if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
         if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
         long otype = OrderGetInteger(ORDER_TYPE);
         int dir = (otype == ORDER_TYPE_BUY_LIMIT || otype == ORDER_TYPE_BUY_STOP ||
                    otype == ORDER_TYPE_BUY) ? 1 : -1;
         double entry = OrderGetDouble(ORDER_PRICE_OPEN);
         double vol   = OrderGetDouble(ORDER_VOLUME_CURRENT);
         double effSL = (g_newSL > 0 ? g_newSL : OrderGetDouble(ORDER_SL));
         double effTP = (g_newTP > 0 ? g_newTP : OrderGetDouble(ORDER_TP));
         bool bad = false;
         if(effSL > 0)
         {
            if((dir > 0 && effSL < entry) || (dir < 0 && effSL > entry))
            { sumSL += ProfitAtTarget(entry, dir, vol, effSL); cntSL++; }
            else bad = true;
         }
         if(effTP > 0)
         {
            if((dir > 0 && effTP > entry) || (dir < 0 && effTP < entry))
            { sumTP += ProfitAtTarget(entry, dir, vol, effTP); cntTP++; }
            else bad = true;
         }
         if(bad) skip++;
      }
   }

   string skipTxt = (skip > 0) ? StringFormat(" | bo qua %d", skip) : "";
   if(cntSL > 0)
      SetLabelText(O_LBL_EDIT_SL, StringFormat("Neu cham SL: %s USD (%d lenh%s)",
                                              MoneyStr(sumSL), cntSL, skipTxt));
   else
      SetLabelText(O_LBL_EDIT_SL, StringFormat("Neu cham SL: -%s", skipTxt));
   if(cntTP > 0)
      SetLabelText(O_LBL_EDIT_TP, StringFormat("Neu cham TP: %s USD (%d lenh%s)",
                                              MoneyStr(sumTP), cntTP, skipTxt));
   else
      SetLabelText(O_LBL_EDIT_TP, StringFormat("Neu cham TP: -%s", skipTxt));
}

//+------------------------------------------------------------------+
//| Ap dung SL/TP moi cho tat ca lenh da mo trong pham vi            |
//| 0 = giu nguyen phia do. Lenh co SL/TP moi sai huong thi bo qua.   |
//+------------------------------------------------------------------+
void ApplyEditSLTP()
{
   ReadEdits();
   CalcEditPL();
   if(g_newSL <= 0 && g_newTP <= 0)
   {
      g_status = "Nhap SL moi hoac TP moi (0 = giu nguyen).";
      UpdateCalcLabels();
      return;
   }

   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(10);
   int ok = 0, fail = 0, skip = 0;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      int dir = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1 : -1;
      double entry = PositionGetDouble(POSITION_PRICE_OPEN);
      double newSL = (g_newSL > 0 ? g_newSL : PositionGetDouble(POSITION_SL));
      double newTP = (g_newTP > 0 ? g_newTP : PositionGetDouble(POSITION_TP));
      bool bad = false;
      if(g_newSL > 0 && !((dir > 0 && newSL < entry) || (dir < 0 && newSL > entry))) bad = true;
      if(g_newTP > 0 && !((dir > 0 && newTP > entry) || (dir < 0 && newTP < entry))) bad = true;
      if(bad)
      {
         skip++;
         Print("TTL EDIT SKIP vi the ", (long)ticket, " entry=", DoubleToString(entry, _Digits),
               " newSL=", DoubleToString(newSL, _Digits), " newTP=", DoubleToString(newTP, _Digits));
         continue;
      }
      if(trade.PositionModify(ticket, NormPrice(newSL), NormPrice(newTP))) ok++;
      else
      {
         fail++;
         Print("TTL EDIT FAIL vi the ", (long)ticket, " retcode=", (int)trade.ResultRetcode());
      }
   }

   if(g_editScope == 1)
   {
      for(int i = OrdersTotal() - 1; i >= 0; i--)
      {
         ulong ticket = OrderGetTicket(i);
         if(ticket == 0) continue;
         if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
         if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
         long otype = OrderGetInteger(ORDER_TYPE);
         int dir = (otype == ORDER_TYPE_BUY_LIMIT || otype == ORDER_TYPE_BUY_STOP ||
                    otype == ORDER_TYPE_BUY) ? 1 : -1;
         double entry = OrderGetDouble(ORDER_PRICE_OPEN);
         double newSL = (g_newSL > 0 ? g_newSL : OrderGetDouble(ORDER_SL));
         double newTP = (g_newTP > 0 ? g_newTP : OrderGetDouble(ORDER_TP));
         bool bad = false;
         if(g_newSL > 0 && !((dir > 0 && newSL < entry) || (dir < 0 && newSL > entry))) bad = true;
         if(g_newTP > 0 && !((dir > 0 && newTP > entry) || (dir < 0 && newTP < entry))) bad = true;
         if(bad)
         {
            skip++;
            Print("TTL EDIT SKIP lenh cho ", (long)ticket, " entry=", DoubleToString(entry, _Digits),
                  " newSL=", DoubleToString(newSL, _Digits), " newTP=", DoubleToString(newTP, _Digits));
            continue;
         }
         ENUM_ORDER_TYPE_TIME tt = (ENUM_ORDER_TYPE_TIME)OrderGetInteger(ORDER_TYPE_TIME);
         datetime exp = (datetime)OrderGetInteger(ORDER_TIME_EXPIRATION);
         if(trade.OrderModify(ticket, NormPrice(entry), NormPrice(newSL), NormPrice(newTP), tt, exp)) ok++;
         else
         {
            fail++;
            Print("TTL EDIT FAIL lenh cho ", (long)ticket, " retcode=", (int)trade.ResultRetcode());
         }
      }
   }

   Print("TTL EDITED ok=", ok, " skip=", skip, " fail=", fail,
         " newSL=", DoubleToString(g_newSL, _Digits), " newTP=", DoubleToString(g_newTP, _Digits));
   g_status = StringFormat("Da sua SL/TP: %d lenh, bo qua: %d, loi: %d.", ok, skip, fail);
   UpdateCalcLabels();
   CalcEditPL();
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Cap nhat gia / trang thai theo tick                              |
//+------------------------------------------------------------------+
void UpdateLiveInfo()
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(ask <= 0 || bid <= 0) return;
   double spread = (ask - bid) / _Point;
   SetLabelText(O_LBL_LIVE, StringFormat("Gia: %s / %s  Spread: %.1f point",
                                         DoubleToString(bid, _Digits),
                                         DoubleToString(ask, _Digits), spread));
   int oc = 0, pc = 0;
   double profit = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagic &&
         PositionGetString(POSITION_SYMBOL) == _Symbol)
      {
         pc++;
         profit += PositionGetDouble(POSITION_PROFIT);
      }
   }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) == InpMagic &&
         OrderGetString(ORDER_SYMBOL) == _Symbol)
         oc++;
   }
   SetLabelText(O_LBL_OPEN, StringFormat("Dang mo: %d vi the (%s USD)  |  Cho: %d lenh",
                                         pc, MoneyStr(profit), oc));
   CalcEditPL();
}

//+------------------------------------------------------------------+
//| Entry points                                                     |
//+------------------------------------------------------------------+
int OnInit()
{
   trade.SetExpertMagicNumber(InpMagic);
   CreatePanel();
   CreateLines();
   RecalcAndRefresh();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   DeleteAllObjects();
   ChartRedraw(0);
}

void OnTick()
{
   UpdateLiveInfo();
}

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   //--- Keo duong tren chart: cap nhat gia tu duong ve panel
   if(id == CHARTEVENT_OBJECT_DRAG)
   {
      bool changed = false;
      if(sparam == O_LINE_HIGH) { double p = LinePrice(O_LINE_HIGH); if(p > 0) { g_priceHigh = NormPrice(p); changed = true; } }
      if(sparam == O_LINE_LOW)  { double p = LinePrice(O_LINE_LOW);  if(p > 0) { g_priceLow  = NormPrice(p); changed = true; } }
      if(sparam == O_LINE_SL)   { double p = LinePrice(O_LINE_SL);   if(p > 0) { g_sl        = NormPrice(p); changed = true; } }
      if(sparam == O_LINE_TP)   { double p = LinePrice(O_LINE_TP);   if(p > 0) { g_tp        = NormPrice(p); changed = true; } }
      if(changed)
      {
         if(g_priceLow > g_priceHigh) { double t = g_priceLow; g_priceLow = g_priceHigh; g_priceHigh = t; }
         Recalc();
         RefreshEdits();
         UpdateCalcLabels();
         ChartRedraw(0);
      }
      return;
   }

   //--- Sua xong o nhap tren panel
   if(id == CHARTEVENT_OBJECT_ENDEDIT)
   {
      if(sparam == O_EDT_HIGH || sparam == O_EDT_LOW || sparam == O_EDT_STEP ||
         sparam == O_EDT_LOT  || sparam == O_EDT_SL  || sparam == O_EDT_TP ||
         sparam == O_EDT_MAX  || sparam == O_EDT_NEWSL || sparam == O_EDT_NEWTP)
      {
         RecalcAndRefresh();
      }
      return;
   }

   if(id != CHARTEVENT_OBJECT_CLICK) return;

   if(sparam == O_BTN_BUY)
   {
      g_dir = 1;
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_SELL)
   {
      g_dir = -1;
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_CALC)
   {
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_PLACE)
   {
      PlaceOrders();
   }
   else if(sparam == O_BTN_CANCEL)
   {
      CancelPending();
   }
   else if(sparam == O_BTN_CLOSE)
   {
      CloseAll();
   }
   else if(sparam == O_BTN_SCOPE)
   {
      g_editScope = 1 - g_editScope;
      RefreshEdits();
      CalcEditPL();
      ChartRedraw(0);
   }
   else if(sparam == O_BTN_APPLY)
   {
      ApplyEditSLTP();
   }
   else if(sparam == O_BTN_P1)
   {
      g_lot = 0.10; g_maxLoss = 1000.0;
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_P2)
   {
      g_lot = 0.30; g_maxLoss = 1000.0;
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_TP)
   {
      g_tpOn = !g_tpOn;
      if(g_tpOn && g_tp <= 0)
         g_tp = NormPrice(g_dir < 0 ? g_priceLow - 10.0 : g_priceHigh + 10.0);
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_LOTM)
   {
      g_lot = NormLot(g_lot - 0.01);
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_LOTP)
   {
      g_lot = NormLot(g_lot + 0.01);
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_SLM)
   {
      g_sl = NormPrice(g_sl - 1.0);
      RecalcAndRefresh();
   }
   else if(sparam == O_BTN_SLP)
   {
      g_sl = NormPrice(g_sl + 1.0);
      RecalcAndRefresh();
   }
}
//+------------------------------------------------------------------+
