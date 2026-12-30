//+------------------------------------------------------------------+
//|  JOSH RSI Divergence: price makes a further swing, RSI does not   |
//|  go along. Named once the candles after the swing have closed,    |
//|  and then it stays.                                               |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/rsi-divergence"
#property version   "1.00"
#property description "RSI with its divergences drawn on RSI and on the price, confirmed on closed candles. Alert on screen and phone."
#property indicator_separate_window
#property indicator_buffers 3
#property indicator_plots   1
#property indicator_label1  "RSI"
#property indicator_type1   DRAW_LINE
#property indicator_color1  C'112,152,232'
#property indicator_width1  2
#property indicator_level1  70
#property indicator_level2  50
#property indicator_level3  30
#property indicator_levelcolor C'96,110,138'
#property indicator_levelstyle STYLE_DOT
#property indicator_minimum 0
#property indicator_maximum 100

input group "RSI"
input int    InpPeriod = 14;       // Candles
input ENUM_APPLIED_PRICE InpPrice = PRICE_CLOSE; // Price
input group "Divergence"
input int    InpBefore = 5;        // Candles before the swing
input int    InpAfter  = 5;        // Candles after it, then it is confirmed
input int    InpLeast  = 5;        // Candles between two swings, at least
input int    InpMost   = 60;       // Candles between two swings, at most
input bool   InpHalf   = false;    // Bullish below 50 only, bearish above 50 only
input bool   InpHidden = false;    // Hidden divergences too
input bool   InpChart  = true;     // Draw them on the price too
input group "Alerts, when it is confirmed"
input bool   InpAlert  = false;    // On the screen
input bool   InpPush   = false;    // To my phone

double rsi[], gain[], loss[]; string PRE = "JOSH_RD_"; datetime told = 0;
int hiBar = -1, loBar = -1; // the last swing on each side

int OnInit()
  {
   if(InpBefore < 1 || InpAfter < 1 || InpPeriod < 2) return INIT_PARAMETERS_INCORRECT;
   SetIndexBuffer(0, rsi); SetIndexBuffer(1, gain, INDICATOR_CALCULATIONS); SetIndexBuffer(2, loss, INDICATOR_CALCULATIONS); PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, InpPeriod); PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   IndicatorSetInteger(INDICATOR_DIGITS, 1); IndicatorSetString(INDICATOR_SHORTNAME, "JOSH RSI Divergence (" + (string)InpPeriod + ")"); return INIT_SUCCEEDED;
  }
double Price(const double o, const double h, const double l, const double c)
  {
   switch(InpPrice) { case PRICE_OPEN: return o; case PRICE_HIGH: return h; case PRICE_LOW: return l; case PRICE_MEDIAN: return (h + l) / 2; case PRICE_TYPICAL: return (h + l + c) / 3; case PRICE_WEIGHTED: return (h + l + 2 * c) / 4; }
   return c;
  }
void OnDeinit(const int reason) { ObjectsDeleteAll(0, PRE); }
void Mark(const datetime t1, const double y1, const datetime t2, const double y2, const double p1, const double p2, const string what, const bool top, const bool hidden)
  {
   color ink = top ? C'222,92,88' : C'56,180,139'; string id = PRE + (top ? "H" : "L") + IntegerToString((long)t2); int win = ChartWindowFind(); if(win < 0) return;
   for(int k = 0; k < (InpChart ? 2 : 1); k++)
     {
      string n = id + (string)k; ObjectCreate(0, n, OBJ_TREND, k == 0 ? win : 0, t1, k == 0 ? y1 : p1, t2, k == 0 ? y2 : p2); ObjectSetInteger(0, n, OBJPROP_COLOR, ink); ObjectSetInteger(0, n, OBJPROP_WIDTH, hidden ? 1 : 2);
      ObjectSetInteger(0, n, OBJPROP_STYLE, hidden ? STYLE_DOT : STYLE_SOLID); ObjectSetInteger(0, n, OBJPROP_RAY_RIGHT, false); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
     }
   ObjectCreate(0, id + "t", OBJ_TEXT, win, t2, y2); ObjectSetString(0, id + "t", OBJPROP_TEXT, what); ObjectSetInteger(0, id + "t", OBJPROP_COLOR, ink); ObjectSetInteger(0, id + "t", OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, id + "t", OBJPROP_ANCHOR, top ? ANCHOR_LOWER : ANCHOR_UPPER); ObjectSetInteger(0, id + "t", OBJPROP_SELECTABLE, false); ObjectSetInteger(0, id + "t", OBJPROP_HIDDEN, true);
  }
int OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   if(total < InpPeriod + InpBefore + InpAfter + 2) return 0;
   for(int i = prev > 1 ? prev - 1 : 0; i < total; i++) // RSI with Wilder's smoothing, as MetaTrader and TradingView show it
     {
      double d = i == 0 ? 0 : Price(open[i], high[i], low[i], close[i]) - Price(open[i - 1], high[i - 1], low[i - 1], close[i - 1]), u = MathMax(d, 0), w = MathMax(-d, 0);
      if(i < InpPeriod) { gain[i] = i == 0 ? 0 : gain[i - 1] + u; loss[i] = i == 0 ? 0 : loss[i - 1] + w; rsi[i] = EMPTY_VALUE; continue; }
      gain[i] = i == InpPeriod ? (gain[i - 1] + u) / InpPeriod : (gain[i - 1] * (InpPeriod - 1) + u) / InpPeriod; loss[i] = i == InpPeriod ? (loss[i - 1] + w) / InpPeriod : (loss[i - 1] * (InpPeriod - 1) + w) / InpPeriod;
      rsi[i] = loss[i] == 0 ? (gain[i] == 0 ? 50 : 100) : 100 - 100 / (1 + gain[i] / loss[i]);
     }
   if(prev == 0) { hiBar = loBar = -1; ObjectsDeleteAll(0, PRE); }
   for(int i = prev == 0 ? MathMax(InpPeriod + InpBefore + InpAfter + 1, total - 5000) : prev; i < total; i++) // each candle that has just begun: the one before it has closed
     {
      int m = i - 1 - InpAfter; bool top = true, bottom = true;
      for(int k = 1; k <= InpBefore; k++) { if(rsi[m - k] > rsi[m]) top = false; if(rsi[m - k] < rsi[m]) bottom = false; }
      for(int k = 1; k <= InpAfter; k++) { if(rsi[m + k] >= rsi[m]) top = false; if(rsi[m + k] <= rsi[m]) bottom = false; }
      string say = "";
      if(top)
        {
         int g = m - hiBar; if(hiBar >= 0 && g >= InpLeast && g <= InpMost && (!InpHalf || rsi[m] > 50))
           {
            if(high[m] > high[hiBar] && rsi[m] < rsi[hiBar]) { Mark(time[hiBar], rsi[hiBar], time[m], rsi[m], high[hiBar], high[m], "Bearish", true, false); say = "Bearish"; }
            else if(InpHidden && high[m] < high[hiBar] && rsi[m] > rsi[hiBar]) { Mark(time[hiBar], rsi[hiBar], time[m], rsi[m], high[hiBar], high[m], "Hidden", true, true); say = "Hidden bearish"; }
           }
         hiBar = m;
        }
      if(bottom)
        {
         int g = m - loBar; if(loBar >= 0 && g >= InpLeast && g <= InpMost && (!InpHalf || rsi[m] < 50))
           {
            if(low[m] < low[loBar] && rsi[m] > rsi[loBar]) { Mark(time[loBar], rsi[loBar], time[m], rsi[m], low[loBar], low[m], "Bullish", false, false); say = "Bullish"; }
            else if(InpHidden && low[m] > low[loBar] && rsi[m] < rsi[loBar]) { Mark(time[loBar], rsi[loBar], time[m], rsi[m], low[loBar], low[m], "Hidden", false, true); say = "Hidden bullish"; }
           }
         loBar = m;
        }
      if(prev > 0 && say != "" && told != time[i]) { told = time[i]; string t = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": " + say + " RSI divergence"; if(InpAlert) Alert(t); if(InpPush) SendNotification(t); }
     }
   return total;
  }
//+------------------------------------------------------------------+
