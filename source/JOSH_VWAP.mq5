//+------------------------------------------------------------------+
//|  JOSH VWAP: the average price weighted by volume, from the start  |
//|  of the day, week or month, with two bands and the last finished  |
//|  VWAP carried on.                                                 |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/vwap"
#property version   "1.00"
#property description "VWAP from the start of the day, week or month, two bands of deviations, and the last finished VWAP."
#property indicator_chart_window
#property indicator_buffers 14
#property indicator_plots   7
#property indicator_label1  "Inside the first band"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  C'18,30,58',C'18,30,58'
#property indicator_label2  "VWAP"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'224,170,64'
#property indicator_width2  2
#property indicator_label3  "Band 1, above"
#property indicator_type3   DRAW_LINE
#property indicator_color3  C'70,112,196'
#property indicator_label4  "Band 1, below"
#property indicator_type4   DRAW_LINE
#property indicator_color4  C'70,112,196'
#property indicator_label5  "Band 2, above"
#property indicator_type5   DRAW_LINE
#property indicator_color5  C'79,140,255'
#property indicator_label6  "Band 2, below"
#property indicator_type6   DRAW_LINE
#property indicator_color6  C'79,140,255'
#property indicator_label7  "Last finished VWAP"
#property indicator_type7   DRAW_LINE
#property indicator_color7  C'150,122,66'
#property indicator_style7  STYLE_DOT

enum ENUM_SPAN { DAY = PERIOD_D1, WEEK = PERIOD_W1, MONTH = PERIOD_MN1 };
input group "VWAP"
input ENUM_SPAN InpSpan  = DAY;    // Starts anew each
input bool      InpReal  = false;  // Real volume, where the broker sends it (else ticks)
input bool      InpPrior = true;   // Carry the last finished VWAP on
input group "Bands"
input double    InpOne   = 1.0;    // First band, deviations (0 = none)
input double    InpTwo   = 2.0;    // Second band, deviations (0 = none)
input group "Alerts, when the candle has closed"
input bool      InpCross = false;  // Price crosses VWAP
input bool      InpFar   = false;  // Price reaches the second band
input bool      InpPush  = false;  // Also to my phone

double fa[], fb[], vw[], u1[], d1[], u2[], d2[], pv[], sv[], sp[], sq[], last[], at[], side[];
datetime told = 0;

color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }
// The day, week or month a candle belongs to, as a number. Weeks begin on Sunday.
long Span(const datetime t)
  {
   if(InpSpan == DAY) return (long)t / 86400;
   if(InpSpan == WEEK) return ((long)t / 86400 + 4) / 7;
   MqlDateTime d; TimeToStruct(t, d); return d.year * 12 + d.mon;
  }
int OnInit()
  {
   SetIndexBuffer(0, fa); SetIndexBuffer(1, fb); SetIndexBuffer(2, vw); SetIndexBuffer(3, u1); SetIndexBuffer(4, d1); SetIndexBuffer(5, u2); SetIndexBuffer(6, d2); SetIndexBuffer(7, pv);
   SetIndexBuffer(8, sv, INDICATOR_CALCULATIONS); SetIndexBuffer(9, sp, INDICATOR_CALCULATIONS); SetIndexBuffer(10, sq, INDICATOR_CALCULATIONS); SetIndexBuffer(11, last, INDICATOR_CALCULATIONS); SetIndexBuffer(12, at, INDICATOR_CALCULATIONS); SetIndexBuffer(13, side, INDICATOR_CALCULATIONS);
   for(int i = 0; i < 7; i++) PlotIndexSetDouble(i, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, false); color t = Thin(C'79,140,255', .13); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, t); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, t);
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits); IndicatorSetString(INDICATOR_SHORTNAME, "JOSH VWAP");
   if(PeriodSeconds(_Period) >= PeriodSeconds((ENUM_TIMEFRAMES)InpSpan)) Print("JOSH VWAP: choose a chart below the VWAP's own span.");
   return INIT_SUCCEEDED;
  }
int OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   if(total < 3 || PeriodSeconds(_Period) >= PeriodSeconds((ENUM_TIMEFRAMES)InpSpan)) return 0;
   for(int i = prev > 1 ? prev - 1 : 0; i < total; i++)
     {
      double p = (high[i] + low[i] + close[i]) / 3, v = (double)(InpReal && vol[i] > 0 ? vol[i] : tick[i]); at[i] = (double)Span(time[i]); bool fresh = i == 0 || at[i] != at[i - 1]; side[i] = i == 0 ? 0 : fresh ? 1 - side[i - 1] : side[i - 1];
      sv[i] = (fresh ? 0 : sv[i - 1]) + v; sp[i] = (fresh ? 0 : sp[i - 1]) + v * p; sq[i] = (fresh ? 0 : sq[i - 1]) + v * p * p;
      last[i] = i == 0 ? 0 : fresh ? (sv[i - 1] > 0 ? sp[i - 1] / sv[i - 1] : 0) : last[i - 1];
      fa[i] = fb[i] = vw[i] = u1[i] = d1[i] = u2[i] = d2[i] = pv[i] = EMPTY_VALUE;
      if(fresh || sv[i] <= 0) continue; // the first candle of a span stays empty, so that the lines do not join across it
      double w = sp[i] / sv[i], dev = MathSqrt(MathMax(0, sq[i] / sv[i] - w * w)); vw[i] = w;
      if(InpOne > 0) { u1[i] = w + dev * InpOne; d1[i] = w - dev * InpOne; bool odd = side[i] > .5; fa[i] = odd ? u1[i] : d1[i]; fb[i] = odd ? d1[i] : u1[i]; } // the sides change places with every start: so the shade does not run on into the next one
      if(InpTwo > 0) { u2[i] = w + dev * InpTwo; d2[i] = w - dev * InpTwo; }
      if(InpPrior && last[i] > 0) pv[i] = last[i];
     }
   int c = total - 2;
   if(prev > 0 && c > 1 && told != time[c] && vw[c] != EMPTY_VALUE && vw[c - 1] != EMPTY_VALUE)
     {
      bool cross = InpCross && (close[c] > vw[c]) != (close[c - 1] > vw[c - 1]), far = InpFar && InpTwo > 0 && u2[c - 1] != EMPTY_VALUE && (close[c] >= u2[c] || close[c] <= d2[c]) && close[c - 1] < u2[c - 1] && close[c - 1] > d2[c - 1];
      if(cross || far) { told = time[c]; string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + (cross ? ": price crossed VWAP at " : ": price reached the second VWAP band at ") + DoubleToString(close[c], _Digits); Alert(m); if(InpPush) SendNotification(m); }
     }
   return total;
  }
//+------------------------------------------------------------------+
