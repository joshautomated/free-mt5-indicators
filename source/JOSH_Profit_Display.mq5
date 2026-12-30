//+------------------------------------------------------------------+
//|  JOSH Profit Display: what your open trades on this market stand  |
//|  at, in money, in pips and in per cent, and what the stop and the |
//|  target would pay.                                                |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/profit-display"
#property version   "1.00"
#property description "Open profit on the chart: money, pips, per cent of the balance, the result at your stops and at your targets."
#property indicator_chart_window
#property indicator_plots 0

input bool             InpAll    = false;             // All markets, not only this chart's
input bool             InpMoney  = true;              // Money
input bool             InpPips   = true;              // Pips or points
input bool             InpPart   = true;              // Per cent of the balance
input bool             InpEnds   = true;              // At the stops, at the targets, reward to risk
input ENUM_BASE_CORNER InpCorner = CORNER_LEFT_UPPER; // Corner
input int              InpSize   = 16;                // Size of the first line
input bool             InpPlate  = true;              // A plate behind the words

const string PRE = "JOSH_PD_"; int rows = 0, big[]; string txt[]; color ink[];

color  Ink()  { uint c = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND); return ((c & 255) * 30 + ((c >> 8) & 255) * 59 + ((c >> 16) & 255) * 11 > 12800) ? C'52,64,86' : C'205,217,238'; }
double Pip(const string s) { int d = (int)SymbolInfoInteger(s, SYMBOL_DIGITS); bool fx = SymbolInfoInteger(s, SYMBOL_TRADE_CALC_MODE) == SYMBOL_CALC_MODE_FOREX && d >= 3 && StringFind(s, "XA") < 0; return fx ? SymbolInfoDouble(s, SYMBOL_POINT) * ((d == 3 || d == 5) ? 10 : 1) : 0; }
int    Px(const int v) { int dpi = (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI); return (int)MathRound(v * (dpi > 0 ? dpi : 96) / 96.0); } // on a screen set to 150% the distances grow with the letters
int    Top(const bool right) { return Px(right ? 46 : ChartGetInteger(0, CHART_SHOW_ONE_CLICK) ? 104 : 28); } // under the chart's title, the one-click buttons or a robot's name
string Signed(const double x, const int digits) { return (x > 0 ? "+" : "") + DoubleToString(x, digits); }
void Row(const string text, const color c, const int size) { ArrayResize(txt, rows + 1); ArrayResize(ink, rows + 1); ArrayResize(big, rows + 1); txt[rows] = text; ink[rows] = c; big[rows] = size; rows++; }
// The rows, one under the other, in the corner you chose, with a plate in the chart's own colour behind them.
void Show(const int before)
  {
   bool right = InpCorner == CORNER_RIGHT_LOWER || InpCorner == CORNER_RIGHT_UPPER, low = InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER; int pad = Px(11), wide = 0, y = Px(8), at[]; ArrayResize(at, rows);
   for(int i = 0; i < rows; i++) { uint w = 0, h = 0; TextSetFont("Arial", -10 * big[i]); TextGetSize(txt[i], w, h); wide = MathMax(wide, (int)w); at[i] = y; y += (int)h + Px(i == 0 ? 5 : 3); }
   int high = y + Px(6), x0 = Px(8), y0 = low ? Px(8) : Top(right); string p = PRE + "plate";
   if(InpPlate)
     {
      if(ObjectFind(0, p) < 0) { ObjectCreate(0, p, OBJ_RECTANGLE_LABEL, 0, 0, 0); ObjectSetInteger(0, p, OBJPROP_CORNER, InpCorner); ObjectSetInteger(0, p, OBJPROP_BORDER_TYPE, BORDER_FLAT); ObjectSetInteger(0, p, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, p, OBJPROP_HIDDEN, true); }
      ObjectSetInteger(0, p, OBJPROP_XSIZE, wide + 2 * pad); ObjectSetInteger(0, p, OBJPROP_YSIZE, high); ObjectSetInteger(0, p, OBJPROP_XDISTANCE, right ? x0 + wide + 2 * pad : x0); ObjectSetInteger(0, p, OBJPROP_YDISTANCE, low ? y0 + high : y0);
      ObjectSetInteger(0, p, OBJPROP_BGCOLOR, (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND)); ObjectSetInteger(0, p, OBJPROP_COLOR, Ink() == C'52,64,86' ? C'196,206,222' : C'44,58,88');
     }
   for(int i = 0; i < rows; i++)
     {
      string n = PRE + (string)i; if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_CORNER, InpCorner); ObjectSetInteger(0, n, OBJPROP_ANCHOR, right ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); }
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE, x0 + pad); ObjectSetInteger(0, n, OBJPROP_YDISTANCE, low ? y0 + high - at[i] : y0 + at[i]); ObjectSetString(0, n, OBJPROP_TEXT, txt[i]); ObjectSetInteger(0, n, OBJPROP_COLOR, ink[i]); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, big[i]);
     }
   for(int i = rows; i < before; i++) ObjectDelete(0, PRE + (string)i); ChartRedraw();
  }
void Draw()
  {
   int old = rows; rows = 0; double money = 0, dist = 0, lots = 0, stops = 0, aims = 0; int trades = 0, noStop = 0, noAim = 0; bool pips = true; string cur = AccountInfoString(ACCOUNT_CURRENCY);
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong id = PositionGetTicket(i); if(id == 0) continue; string s = PositionGetString(POSITION_SYMBOL); if(!InpAll && s != _Symbol) continue;
      double v = PositionGetDouble(POSITION_VOLUME), o = PositionGetDouble(POSITION_PRICE_OPEN), c = PositionGetDouble(POSITION_PRICE_CURRENT), sl = PositionGetDouble(POSITION_SL), tp = PositionGetDouble(POSITION_TP), p = 0; bool buy = PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY; ENUM_ORDER_TYPE type = buy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      trades++; lots += v; money += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP); double pip = Pip(s); if(pip <= 0) pips = false; dist += (buy ? c - o : o - c) / (pip > 0 ? pip : 1) * v;
      if(sl > 0 && OrderCalcProfit(type, s, v, o, sl, p)) stops += p; else noStop++; if(tp > 0 && OrderCalcProfit(type, s, v, o, tp, p)) aims += p; else noAim++;
     }
   color grey = Ink(), good = C'56,180,139', bad = C'222,92,88';
   if(trades == 0) Row("No open trade" + (InpAll ? "" : " on " + _Symbol), grey, 10);
   else
     {
      double base = AccountInfoDouble(ACCOUNT_BALANCE), avg = lots > 0 ? dist / lots : 0; string first = InpMoney ? Signed(money, 2) + " " + cur : "", more = "";
      if(InpPips && !InpAll) more = Signed(avg, pips ? 1 : _Digits) + (pips ? " pips" : ""); if(InpPart && base > 0) more += (more == "" ? "" : "   ") + Signed(money / base * 100, 2) + "%";
      if(first == "") { first = more; more = ""; } if(first != "") Row(first, money >= 0 ? good : bad, InpSize); if(more != "") Row(more, grey, 10);
      Row((string)trades + (trades == 1 ? " trade, " : " trades, ") + DoubleToString(lots, 2) + " lots", grey, 10);
      if(InpEnds)
        {
         Row("At the stops: " + (noStop == trades ? "no stop set" : Signed(stops, 2) + " " + cur + (noStop > 0 ? ", " + (string)noStop + " without a stop" : "")), noStop > 0 ? C'224,160,48' : grey, 10);
         Row("At the targets: " + (noAim == trades ? "no target set" : Signed(aims, 2) + " " + cur + (noAim > 0 ? ", " + (string)noAim + " without a target" : "")), grey, 10);
         if(noStop == 0 && noAim == 0 && stops < 0 && aims > 0) Row("Reward to risk: " + DoubleToString(aims / -stops, 2) + " to 1", grey, 10);
        }
     }
   Show(old);
  }
int  OnInit() { IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Profit Display"); EventSetTimer(1); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { EventKillTimer(); ObjectsDeleteAll(0, PRE); }
void OnTimer() { Draw(); }
int  OnCalculate(const int total, const int prev, const int begin, const double &price[]) { Draw(); return total; }
//+------------------------------------------------------------------+
