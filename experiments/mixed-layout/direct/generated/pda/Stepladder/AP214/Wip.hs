{-# LANGUAGE BangPatterns, DuplicateRecordFields, NoFieldSelectors #-}
-- Generated alongside the immutable native representation; edit generate_wip.py.
module Stepladder.AP214.Wip where

import Prelude
import Control.Monad.ST (runST)
import qualified Data.Int as I
import qualified Data.Primitive.PrimArray as A
import qualified Data.Primitive.SmallArray as S
import qualified Data.Text as T
import qualified Prelude as P
import qualified Stepladder.AP214 as Domain
import qualified Stepladder.AP214.Components as Parts
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Types as M
import qualified Stepladder.Internal.PDA.Spans as Span

type WipAmountOfSubstanceMeasure = Domain.AmountOfSubstanceMeasure
renderAmountOfSubstanceMeasure :: Span.RenderedStrings -> WipAmountOfSubstanceMeasure -> Domain.AmountOfSubstanceMeasure
renderAmountOfSubstanceMeasure _ value = value

type WipAreaMeasure = Domain.AreaMeasure
renderAreaMeasure :: Span.RenderedStrings -> WipAreaMeasure -> Domain.AreaMeasure
renderAreaMeasure _ value = value

type WipBoxHeight = Domain.BoxHeight
renderBoxHeight :: Span.RenderedStrings -> WipBoxHeight -> Domain.BoxHeight
renderBoxHeight _ value = value

type WipBoxRotateAngle = Domain.BoxRotateAngle
renderBoxRotateAngle :: Span.RenderedStrings -> WipBoxRotateAngle -> Domain.BoxRotateAngle
renderBoxRotateAngle _ value = value

type WipBoxSlantAngle = Domain.BoxSlantAngle
renderBoxSlantAngle :: Span.RenderedStrings -> WipBoxSlantAngle -> Domain.BoxSlantAngle
renderBoxSlantAngle _ value = value

type WipBoxWidth = Domain.BoxWidth
renderBoxWidth :: Span.RenderedStrings -> WipBoxWidth -> Domain.BoxWidth
renderBoxWidth _ value = value

type WipCelsiusTemperatureMeasure = Domain.CelsiusTemperatureMeasure
renderCelsiusTemperatureMeasure :: Span.RenderedStrings -> WipCelsiusTemperatureMeasure -> Domain.CelsiusTemperatureMeasure
renderCelsiusTemperatureMeasure _ value = value

type WipContextDependentMeasure = Domain.ContextDependentMeasure
renderContextDependentMeasure :: Span.RenderedStrings -> WipContextDependentMeasure -> Domain.ContextDependentMeasure
renderContextDependentMeasure _ value = value

type WipCountMeasure = Domain.CountMeasure
renderCountMeasure :: Span.RenderedStrings -> WipCountMeasure -> Domain.CountMeasure
renderCountMeasure _ value = value

type WipCurveToleranceDeviation = Domain.CurveToleranceDeviation
renderCurveToleranceDeviation :: Span.RenderedStrings -> WipCurveToleranceDeviation -> Domain.CurveToleranceDeviation
renderCurveToleranceDeviation _ value = value

type WipCurveToleranceParameter = Domain.CurveToleranceParameter
renderCurveToleranceParameter :: Span.RenderedStrings -> WipCurveToleranceParameter -> Domain.CurveToleranceParameter
renderCurveToleranceParameter _ value = value

type WipDayInMonthNumber = Domain.DayInMonthNumber
renderDayInMonthNumber :: Span.RenderedStrings -> WipDayInMonthNumber -> Domain.DayInMonthNumber
renderDayInMonthNumber _ value = value

newtype WipDescriptiveMeasure
  = WipDescriptiveMeasure
      { descriptiveMeasureValue :: (Span.TextValueSpan)
      }

renderDescriptiveMeasure :: Span.RenderedStrings -> WipDescriptiveMeasure -> Domain.DescriptiveMeasure
renderDescriptiveMeasure strings (WipDescriptiveMeasure field_value) =
  Domain.DescriptiveMeasure (Span.renderTextValue strings field_value)

type WipDimensionCount = Domain.DimensionCount
renderDimensionCount :: Span.RenderedStrings -> WipDimensionCount -> Domain.DimensionCount
renderDimensionCount _ value = value

type WipElectricCurrentMeasure = Domain.ElectricCurrentMeasure
renderElectricCurrentMeasure :: Span.RenderedStrings -> WipElectricCurrentMeasure -> Domain.ElectricCurrentMeasure
renderElectricCurrentMeasure _ value = value

type WipHourInDay = Domain.HourInDay
renderHourInDay :: Span.RenderedStrings -> WipHourInDay -> Domain.HourInDay
renderHourInDay _ value = value

newtype WipIdentifier
  = WipIdentifier
      { identifierValue :: (Span.TextValueSpan)
      }

renderIdentifier :: Span.RenderedStrings -> WipIdentifier -> Domain.Identifier
renderIdentifier strings (WipIdentifier field_value) =
  Domain.Identifier (Span.renderTextValue strings field_value)

newtype WipLabel
  = WipLabel
      { labelValue :: (Span.TextValueSpan)
      }

renderLabel :: Span.RenderedStrings -> WipLabel -> Domain.Label
renderLabel strings (WipLabel field_value) =
  Domain.Label (Span.renderTextValue strings field_value)

type WipLengthMeasure = Domain.LengthMeasure
renderLengthMeasure :: Span.RenderedStrings -> WipLengthMeasure -> Domain.LengthMeasure
renderLengthMeasure _ value = value

type WipListOfReversibleTopologyItem = Domain.ListOfReversibleTopologyItem
renderListOfReversibleTopologyItem :: Span.RenderedStrings -> WipListOfReversibleTopologyItem -> Domain.ListOfReversibleTopologyItem
renderListOfReversibleTopologyItem _ value = value

type WipListRepresentationItem = Domain.ListRepresentationItem
renderListRepresentationItem :: Span.RenderedStrings -> WipListRepresentationItem -> Domain.ListRepresentationItem
renderListRepresentationItem _ value = value

type WipLuminousIntensityMeasure = Domain.LuminousIntensityMeasure
renderLuminousIntensityMeasure :: Span.RenderedStrings -> WipLuminousIntensityMeasure -> Domain.LuminousIntensityMeasure
renderLuminousIntensityMeasure _ value = value

type WipMassMeasure = Domain.MassMeasure
renderMassMeasure :: Span.RenderedStrings -> WipMassMeasure -> Domain.MassMeasure
renderMassMeasure _ value = value

type WipMinuteInHour = Domain.MinuteInHour
renderMinuteInHour :: Span.RenderedStrings -> WipMinuteInHour -> Domain.MinuteInHour
renderMinuteInHour _ value = value

type WipMonthInYearNumber = Domain.MonthInYearNumber
renderMonthInYearNumber :: Span.RenderedStrings -> WipMonthInYearNumber -> Domain.MonthInYearNumber
renderMonthInYearNumber _ value = value

type WipNonNegativeLengthMeasure = Domain.NonNegativeLengthMeasure
renderNonNegativeLengthMeasure :: Span.RenderedStrings -> WipNonNegativeLengthMeasure -> Domain.NonNegativeLengthMeasure
renderNonNegativeLengthMeasure _ value = value

type WipNumericMeasure = Domain.NumericMeasure
renderNumericMeasure :: Span.RenderedStrings -> WipNumericMeasure -> Domain.NumericMeasure
renderNumericMeasure _ value = value

type WipParameterValue = Domain.ParameterValue
renderParameterValue :: Span.RenderedStrings -> WipParameterValue -> Domain.ParameterValue
renderParameterValue _ value = value

type WipPlaneAngleMeasure = Domain.PlaneAngleMeasure
renderPlaneAngleMeasure :: Span.RenderedStrings -> WipPlaneAngleMeasure -> Domain.PlaneAngleMeasure
renderPlaneAngleMeasure _ value = value

type WipPositiveLengthMeasure = Domain.PositiveLengthMeasure
renderPositiveLengthMeasure :: Span.RenderedStrings -> WipPositiveLengthMeasure -> Domain.PositiveLengthMeasure
renderPositiveLengthMeasure _ value = value

type WipPositivePlaneAngleMeasure = Domain.PositivePlaneAngleMeasure
renderPositivePlaneAngleMeasure :: Span.RenderedStrings -> WipPositivePlaneAngleMeasure -> Domain.PositivePlaneAngleMeasure
renderPositivePlaneAngleMeasure _ value = value

type WipPositiveRatioMeasure = Domain.PositiveRatioMeasure
renderPositiveRatioMeasure :: Span.RenderedStrings -> WipPositiveRatioMeasure -> Domain.PositiveRatioMeasure
renderPositiveRatioMeasure _ value = value

newtype WipPresentableText
  = WipPresentableText
      { presentableTextValue :: (Span.TextValueSpan)
      }

renderPresentableText :: Span.RenderedStrings -> WipPresentableText -> Domain.PresentableText
renderPresentableText strings (WipPresentableText field_value) =
  Domain.PresentableText (Span.renderTextValue strings field_value)

type WipRatioMeasure = Domain.RatioMeasure
renderRatioMeasure :: Span.RenderedStrings -> WipRatioMeasure -> Domain.RatioMeasure
renderRatioMeasure _ value = value

type WipSecondInMinute = Domain.SecondInMinute
renderSecondInMinute :: Span.RenderedStrings -> WipSecondInMinute -> Domain.SecondInMinute
renderSecondInMinute _ value = value

type WipSetOfReversibleTopologyItem = Domain.SetOfReversibleTopologyItem
renderSetOfReversibleTopologyItem :: Span.RenderedStrings -> WipSetOfReversibleTopologyItem -> Domain.SetOfReversibleTopologyItem
renderSetOfReversibleTopologyItem _ value = value

type WipSetRepresentationItem = Domain.SetRepresentationItem
renderSetRepresentationItem :: Span.RenderedStrings -> WipSetRepresentationItem -> Domain.SetRepresentationItem
renderSetRepresentationItem _ value = value

type WipSolidAngleMeasure = Domain.SolidAngleMeasure
renderSolidAngleMeasure :: Span.RenderedStrings -> WipSolidAngleMeasure -> Domain.SolidAngleMeasure
renderSolidAngleMeasure _ value = value

type WipSurfaceToleranceDeviation = Domain.SurfaceToleranceDeviation
renderSurfaceToleranceDeviation :: Span.RenderedStrings -> WipSurfaceToleranceDeviation -> Domain.SurfaceToleranceDeviation
renderSurfaceToleranceDeviation _ value = value

type WipSurfaceToleranceParameter = Domain.SurfaceToleranceParameter
renderSurfaceToleranceParameter :: Span.RenderedStrings -> WipSurfaceToleranceParameter -> Domain.SurfaceToleranceParameter
renderSurfaceToleranceParameter _ value = value

newtype WipText
  = WipText
      { textValue :: (Span.TextValueSpan)
      }

renderText :: Span.RenderedStrings -> WipText -> Domain.Text
renderText strings (WipText field_value) =
  Domain.Text (Span.renderTextValue strings field_value)

newtype WipTextAlignment
  = WipTextAlignment
      { textAlignmentValue :: (WipLabel)
      }

renderTextAlignment :: Span.RenderedStrings -> WipTextAlignment -> Domain.TextAlignment
renderTextAlignment strings (WipTextAlignment field_value) =
  Domain.TextAlignment (renderLabel strings field_value)

newtype WipTextDelineation
  = WipTextDelineation
      { textDelineationValue :: (WipLabel)
      }

renderTextDelineation :: Span.RenderedStrings -> WipTextDelineation -> Domain.TextDelineation
renderTextDelineation strings (WipTextDelineation field_value) =
  Domain.TextDelineation (renderLabel strings field_value)

type WipThermodynamicTemperatureMeasure = Domain.ThermodynamicTemperatureMeasure
renderThermodynamicTemperatureMeasure :: Span.RenderedStrings -> WipThermodynamicTemperatureMeasure -> Domain.ThermodynamicTemperatureMeasure
renderThermodynamicTemperatureMeasure _ value = value

type WipTimeMeasure = Domain.TimeMeasure
renderTimeMeasure :: Span.RenderedStrings -> WipTimeMeasure -> Domain.TimeMeasure
renderTimeMeasure _ value = value

type WipUDirectionCount = Domain.UDirectionCount
renderUDirectionCount :: Span.RenderedStrings -> WipUDirectionCount -> Domain.UDirectionCount
renderUDirectionCount _ value = value

type WipVDirectionCount = Domain.VDirectionCount
renderVDirectionCount :: Span.RenderedStrings -> WipVDirectionCount -> Domain.VDirectionCount
renderVDirectionCount _ value = value

type WipVolumeMeasure = Domain.VolumeMeasure
renderVolumeMeasure :: Span.RenderedStrings -> WipVolumeMeasure -> Domain.VolumeMeasure
renderVolumeMeasure _ value = value

type WipYearNumber = Domain.YearNumber
renderYearNumber :: Span.RenderedStrings -> WipYearNumber -> Domain.YearNumber
renderYearNumber _ value = value

type WipYprRotation = Domain.YprRotation
renderYprRotation :: Span.RenderedStrings -> WipYprRotation -> Domain.YprRotation
renderYprRotation _ value = value

type WipActionItem = Domain.ActionItem
renderActionItem :: Span.RenderedStrings -> WipActionItem -> Domain.ActionItem
renderActionItem _ value = value

type WipActionRequestItem = Domain.ActionRequestItem
renderActionRequestItem :: Span.RenderedStrings -> WipActionRequestItem -> Domain.ActionRequestItem
renderActionRequestItem _ value = value

type WipAheadOrBehind = Domain.AheadOrBehind
renderAheadOrBehind :: Span.RenderedStrings -> WipAheadOrBehind -> Domain.AheadOrBehind
renderAheadOrBehind _ value = value

type WipAngleRelator = Domain.AngleRelator
renderAngleRelator :: Span.RenderedStrings -> WipAngleRelator -> Domain.AngleRelator
renderAngleRelator _ value = value

type WipAnnotationPlaneElement = Domain.AnnotationPlaneElement
renderAnnotationPlaneElement :: Span.RenderedStrings -> WipAnnotationPlaneElement -> Domain.AnnotationPlaneElement
renderAnnotationPlaneElement _ value = value

type WipAnnotationSymbolOccurrenceItem = Domain.AnnotationSymbolOccurrenceItem
renderAnnotationSymbolOccurrenceItem :: Span.RenderedStrings -> WipAnnotationSymbolOccurrenceItem -> Domain.AnnotationSymbolOccurrenceItem
renderAnnotationSymbolOccurrenceItem _ value = value

type WipAnnotationTextOccurrenceItem = Domain.AnnotationTextOccurrenceItem
renderAnnotationTextOccurrenceItem :: Span.RenderedStrings -> WipAnnotationTextOccurrenceItem -> Domain.AnnotationTextOccurrenceItem
renderAnnotationTextOccurrenceItem _ value = value

type WipApprovalItem = Domain.ApprovalItem
renderApprovalItem :: Span.RenderedStrings -> WipApprovalItem -> Domain.ApprovalItem
renderApprovalItem _ value = value

type WipApproximationMethod = Domain.ApproximationMethod
renderApproximationMethod :: Span.RenderedStrings -> WipApproximationMethod -> Domain.ApproximationMethod
renderApproximationMethod _ value = value

type WipAreaOrView = Domain.AreaOrView
renderAreaOrView :: Span.RenderedStrings -> WipAreaOrView -> Domain.AreaOrView
renderAreaOrView _ value = value

type WipAttributeLanguageItem = Domain.AttributeLanguageItem
renderAttributeLanguageItem :: Span.RenderedStrings -> WipAttributeLanguageItem -> Domain.AttributeLanguageItem
renderAttributeLanguageItem _ value = value

data WipAttributeType
  = WipAttributeTypeLabel
      { attributeTypeLabelValue :: !(WipLabel)
      }
  | WipAttributeTypeText
      { attributeTypeTextValue :: !(WipText)
      }

renderAttributeType :: Span.RenderedStrings -> WipAttributeType -> Domain.AttributeType
renderAttributeType strings (WipAttributeTypeLabel field_value) =
  Domain.AttributeTypeLabel (renderLabel strings field_value)
renderAttributeType strings (WipAttributeTypeText field_value) =
  Domain.AttributeTypeText (renderText strings field_value)

type WipAxis2Placement = Domain.Axis2Placement
renderAxis2Placement :: Span.RenderedStrings -> WipAxis2Placement -> Domain.Axis2Placement
renderAxis2Placement _ value = value

type WipBSplineCurveForm = Domain.BSplineCurveForm
renderBSplineCurveForm :: Span.RenderedStrings -> WipBSplineCurveForm -> Domain.BSplineCurveForm
renderBSplineCurveForm _ value = value

type WipBSplineSurfaceForm = Domain.BSplineSurfaceForm
renderBSplineSurfaceForm :: Span.RenderedStrings -> WipBSplineSurfaceForm -> Domain.BSplineSurfaceForm
renderBSplineSurfaceForm _ value = value

type WipBooleanOperand = Domain.BooleanOperand
renderBooleanOperand :: Span.RenderedStrings -> WipBooleanOperand -> Domain.BooleanOperand
renderBooleanOperand _ value = value

type WipBooleanOperator = Domain.BooleanOperator
renderBooleanOperator :: Span.RenderedStrings -> WipBooleanOperator -> Domain.BooleanOperator
renderBooleanOperator _ value = value

type WipBoxCharacteristicSelect = Domain.BoxCharacteristicSelect
renderBoxCharacteristicSelect :: Span.RenderedStrings -> WipBoxCharacteristicSelect -> Domain.BoxCharacteristicSelect
renderBoxCharacteristicSelect _ value = value

type WipCategoryUsageItem = Domain.CategoryUsageItem
renderCategoryUsageItem :: Span.RenderedStrings -> WipCategoryUsageItem -> Domain.CategoryUsageItem
renderCategoryUsageItem _ value = value

type WipCentralOrParallel = Domain.CentralOrParallel
renderCentralOrParallel :: Span.RenderedStrings -> WipCentralOrParallel -> Domain.CentralOrParallel
renderCentralOrParallel _ value = value

type WipCertificationItem = Domain.CertificationItem
renderCertificationItem :: Span.RenderedStrings -> WipCertificationItem -> Domain.CertificationItem
renderCertificationItem _ value = value

data WipCharacterSpacingSelect
  = WipCharacterSpacingSelectReference
      { characterSpacingSelectReferenceValue :: !(M.Ref (Domain.CharacterSpacingSelect))
      }
  | WipCharacterSpacingSelectLengthMeasure
      { characterSpacingSelectLengthMeasureValue :: !(Domain.LengthMeasure)
      }
  | WipCharacterSpacingSelectRatioMeasure
      { characterSpacingSelectRatioMeasureValue :: !(Domain.RatioMeasure)
      }
  | WipCharacterSpacingSelectMeasureWithUnit
      { characterSpacingSelectMeasureWithUnitValue :: !(M.Ref (Domain.MeasureWithUnit))
      }
  | WipCharacterSpacingSelectDescriptiveMeasure
      { characterSpacingSelectDescriptiveMeasureValue :: !(WipDescriptiveMeasure)
      }

renderCharacterSpacingSelect :: Span.RenderedStrings -> WipCharacterSpacingSelect -> Domain.CharacterSpacingSelect
renderCharacterSpacingSelect _ (WipCharacterSpacingSelectReference field_value) =
  Domain.CharacterSpacingSelectReference (field_value)
renderCharacterSpacingSelect _ (WipCharacterSpacingSelectLengthMeasure field_value) =
  Domain.CharacterSpacingSelectLengthMeasure (field_value)
renderCharacterSpacingSelect _ (WipCharacterSpacingSelectRatioMeasure field_value) =
  Domain.CharacterSpacingSelectRatioMeasure (field_value)
renderCharacterSpacingSelect _ (WipCharacterSpacingSelectMeasureWithUnit field_value) =
  Domain.CharacterSpacingSelectMeasureWithUnit (field_value)
renderCharacterSpacingSelect strings (WipCharacterSpacingSelectDescriptiveMeasure field_value) =
  Domain.CharacterSpacingSelectDescriptiveMeasure (renderDescriptiveMeasure strings field_value)

type WipCharacterStyleSelect = Domain.CharacterStyleSelect
renderCharacterStyleSelect :: Span.RenderedStrings -> WipCharacterStyleSelect -> Domain.CharacterStyleSelect
renderCharacterStyleSelect _ value = value

type WipCharacterizedActionDefinition = Domain.CharacterizedActionDefinition
renderCharacterizedActionDefinition :: Span.RenderedStrings -> WipCharacterizedActionDefinition -> Domain.CharacterizedActionDefinition
renderCharacterizedActionDefinition _ value = value

type WipCharacterizedDefinition = Domain.CharacterizedDefinition
renderCharacterizedDefinition :: Span.RenderedStrings -> WipCharacterizedDefinition -> Domain.CharacterizedDefinition
renderCharacterizedDefinition _ value = value

type WipCharacterizedMaterialProperty = Domain.CharacterizedMaterialProperty
renderCharacterizedMaterialProperty :: Span.RenderedStrings -> WipCharacterizedMaterialProperty -> Domain.CharacterizedMaterialProperty
renderCharacterizedMaterialProperty _ value = value

type WipCharacterizedProductDefinition = Domain.CharacterizedProductDefinition
renderCharacterizedProductDefinition :: Span.RenderedStrings -> WipCharacterizedProductDefinition -> Domain.CharacterizedProductDefinition
renderCharacterizedProductDefinition _ value = value

type WipCharacterizedResourceDefinition = Domain.CharacterizedResourceDefinition
renderCharacterizedResourceDefinition :: Span.RenderedStrings -> WipCharacterizedResourceDefinition -> Domain.CharacterizedResourceDefinition
renderCharacterizedResourceDefinition _ value = value

type WipClassUsageEffectivityContextItem = Domain.ClassUsageEffectivityContextItem
renderClassUsageEffectivityContextItem :: Span.RenderedStrings -> WipClassUsageEffectivityContextItem -> Domain.ClassUsageEffectivityContextItem
renderClassUsageEffectivityContextItem _ value = value

type WipClassificationItem = Domain.ClassificationItem
renderClassificationItem :: Span.RenderedStrings -> WipClassificationItem -> Domain.ClassificationItem
renderClassificationItem _ value = value

type WipCompoundItemDefinition = Domain.CompoundItemDefinition
renderCompoundItemDefinition :: Span.RenderedStrings -> WipCompoundItemDefinition -> Domain.CompoundItemDefinition
renderCompoundItemDefinition _ value = value

type WipConfigurationDesignItem = Domain.ConfigurationDesignItem
renderConfigurationDesignItem :: Span.RenderedStrings -> WipConfigurationDesignItem -> Domain.ConfigurationDesignItem
renderConfigurationDesignItem _ value = value

type WipConfiguredEffectivityContextItem = Domain.ConfiguredEffectivityContextItem
renderConfiguredEffectivityContextItem :: Span.RenderedStrings -> WipConfiguredEffectivityContextItem -> Domain.ConfiguredEffectivityContextItem
renderConfiguredEffectivityContextItem _ value = value

type WipConfiguredEffectivityItem = Domain.ConfiguredEffectivityItem
renderConfiguredEffectivityItem :: Span.RenderedStrings -> WipConfiguredEffectivityItem -> Domain.ConfiguredEffectivityItem
renderConfiguredEffectivityItem _ value = value

type WipContractItem = Domain.ContractItem
renderContractItem :: Span.RenderedStrings -> WipContractItem -> Domain.ContractItem
renderContractItem _ value = value

type WipCsgPrimitive = Domain.CsgPrimitive
renderCsgPrimitive :: Span.RenderedStrings -> WipCsgPrimitive -> Domain.CsgPrimitive
renderCsgPrimitive _ value = value

type WipCsgSelect = Domain.CsgSelect
renderCsgSelect :: Span.RenderedStrings -> WipCsgSelect -> Domain.CsgSelect
renderCsgSelect _ value = value

type WipCurveFontOrScaledCurveFontSelect = Domain.CurveFontOrScaledCurveFontSelect
renderCurveFontOrScaledCurveFontSelect :: Span.RenderedStrings -> WipCurveFontOrScaledCurveFontSelect -> Domain.CurveFontOrScaledCurveFontSelect
renderCurveFontOrScaledCurveFontSelect _ value = value

type WipCurveOnSurface = Domain.CurveOnSurface
renderCurveOnSurface :: Span.RenderedStrings -> WipCurveOnSurface -> Domain.CurveOnSurface
renderCurveOnSurface _ value = value

type WipCurveOrRender = Domain.CurveOrRender
renderCurveOrRender :: Span.RenderedStrings -> WipCurveOrRender -> Domain.CurveOrRender
renderCurveOrRender _ value = value

type WipCurveStyleFontSelect = Domain.CurveStyleFontSelect
renderCurveStyleFontSelect :: Span.RenderedStrings -> WipCurveStyleFontSelect -> Domain.CurveStyleFontSelect
renderCurveStyleFontSelect _ value = value

type WipDateAndTimeItem = Domain.DateAndTimeItem
renderDateAndTimeItem :: Span.RenderedStrings -> WipDateAndTimeItem -> Domain.DateAndTimeItem
renderDateAndTimeItem _ value = value

type WipDateItem = Domain.DateItem
renderDateItem :: Span.RenderedStrings -> WipDateItem -> Domain.DateItem
renderDateItem _ value = value

type WipDateTimeOrEventOccurrence = Domain.DateTimeOrEventOccurrence
renderDateTimeOrEventOccurrence :: Span.RenderedStrings -> WipDateTimeOrEventOccurrence -> Domain.DateTimeOrEventOccurrence
renderDateTimeOrEventOccurrence _ value = value

type WipDateTimeSelect = Domain.DateTimeSelect
renderDateTimeSelect :: Span.RenderedStrings -> WipDateTimeSelect -> Domain.DateTimeSelect
renderDateTimeSelect _ value = value

type WipDefinedGlyphSelect = Domain.DefinedGlyphSelect
renderDefinedGlyphSelect :: Span.RenderedStrings -> WipDefinedGlyphSelect -> Domain.DefinedGlyphSelect
renderDefinedGlyphSelect _ value = value

type WipDefinedSymbolSelect = Domain.DefinedSymbolSelect
renderDefinedSymbolSelect :: Span.RenderedStrings -> WipDefinedSymbolSelect -> Domain.DefinedSymbolSelect
renderDefinedSymbolSelect _ value = value

type WipDerivedPropertySelect = Domain.DerivedPropertySelect
renderDerivedPropertySelect :: Span.RenderedStrings -> WipDerivedPropertySelect -> Domain.DerivedPropertySelect
renderDerivedPropertySelect _ value = value

type WipDescriptionAttributeSelect = Domain.DescriptionAttributeSelect
renderDescriptionAttributeSelect :: Span.RenderedStrings -> WipDescriptionAttributeSelect -> Domain.DescriptionAttributeSelect
renderDescriptionAttributeSelect _ value = value

type WipDimensionExtentUsage = Domain.DimensionExtentUsage
renderDimensionExtentUsage :: Span.RenderedStrings -> WipDimensionExtentUsage -> Domain.DimensionExtentUsage
renderDimensionExtentUsage _ value = value

type WipDimensionalCharacteristic = Domain.DimensionalCharacteristic
renderDimensionalCharacteristic :: Span.RenderedStrings -> WipDimensionalCharacteristic -> Domain.DimensionalCharacteristic
renderDimensionalCharacteristic _ value = value

type WipDirectionCountSelect = Domain.DirectionCountSelect
renderDirectionCountSelect :: Span.RenderedStrings -> WipDirectionCountSelect -> Domain.DirectionCountSelect
renderDirectionCountSelect _ value = value

type WipDocumentReferenceItem = Domain.DocumentReferenceItem
renderDocumentReferenceItem :: Span.RenderedStrings -> WipDocumentReferenceItem -> Domain.DocumentReferenceItem
renderDocumentReferenceItem _ value = value

type WipDraughtingCalloutElement = Domain.DraughtingCalloutElement
renderDraughtingCalloutElement :: Span.RenderedStrings -> WipDraughtingCalloutElement -> Domain.DraughtingCalloutElement
renderDraughtingCalloutElement _ value = value

type WipDraughtingModelItemAssociationSelect = Domain.DraughtingModelItemAssociationSelect
renderDraughtingModelItemAssociationSelect :: Span.RenderedStrings -> WipDraughtingModelItemAssociationSelect -> Domain.DraughtingModelItemAssociationSelect
renderDraughtingModelItemAssociationSelect _ value = value

type WipDraughtingTitledItem = Domain.DraughtingTitledItem
renderDraughtingTitledItem :: Span.RenderedStrings -> WipDraughtingTitledItem -> Domain.DraughtingTitledItem
renderDraughtingTitledItem _ value = value

type WipEffectivityItem = Domain.EffectivityItem
renderEffectivityItem :: Span.RenderedStrings -> WipEffectivityItem -> Domain.EffectivityItem
renderEffectivityItem _ value = value

type WipEventOccurrenceItem = Domain.EventOccurrenceItem
renderEventOccurrenceItem :: Span.RenderedStrings -> WipEventOccurrenceItem -> Domain.EventOccurrenceItem
renderEventOccurrenceItem _ value = value

type WipExternalIdentificationItem = Domain.ExternalIdentificationItem
renderExternalIdentificationItem :: Span.RenderedStrings -> WipExternalIdentificationItem -> Domain.ExternalIdentificationItem
renderExternalIdentificationItem _ value = value

type WipFillAreaStyleTileShapeSelect = Domain.FillAreaStyleTileShapeSelect
renderFillAreaStyleTileShapeSelect :: Span.RenderedStrings -> WipFillAreaStyleTileShapeSelect -> Domain.FillAreaStyleTileShapeSelect
renderFillAreaStyleTileShapeSelect _ value = value

type WipFillStyleSelect = Domain.FillStyleSelect
renderFillStyleSelect :: Span.RenderedStrings -> WipFillStyleSelect -> Domain.FillStyleSelect
renderFillStyleSelect _ value = value

type WipFontSelect = Domain.FontSelect
renderFontSelect :: Span.RenderedStrings -> WipFontSelect -> Domain.FontSelect
renderFontSelect _ value = value

type WipFoundedItemSelect = Domain.FoundedItemSelect
renderFoundedItemSelect :: Span.RenderedStrings -> WipFoundedItemSelect -> Domain.FoundedItemSelect
renderFoundedItemSelect _ value = value

type WipGeometricSetSelect = Domain.GeometricSetSelect
renderGeometricSetSelect :: Span.RenderedStrings -> WipGeometricSetSelect -> Domain.GeometricSetSelect
renderGeometricSetSelect _ value = value

type WipGroupItem = Domain.GroupItem
renderGroupItem :: Span.RenderedStrings -> WipGroupItem -> Domain.GroupItem
renderGroupItem _ value = value

type WipIdAttributeSelect = Domain.IdAttributeSelect
renderIdAttributeSelect :: Span.RenderedStrings -> WipIdAttributeSelect -> Domain.IdAttributeSelect
renderIdAttributeSelect _ value = value

type WipIdentificationItem = Domain.IdentificationItem
renderIdentificationItem :: Span.RenderedStrings -> WipIdentificationItem -> Domain.IdentificationItem
renderIdentificationItem _ value = value

type WipInterpolationType = Domain.InterpolationType
renderInterpolationType :: Span.RenderedStrings -> WipInterpolationType -> Domain.InterpolationType
renderInterpolationType _ value = value

type WipInvisibilityContext = Domain.InvisibilityContext
renderInvisibilityContext :: Span.RenderedStrings -> WipInvisibilityContext -> Domain.InvisibilityContext
renderInvisibilityContext _ value = value

type WipInvisibleItem = Domain.InvisibleItem
renderInvisibleItem :: Span.RenderedStrings -> WipInvisibleItem -> Domain.InvisibleItem
renderInvisibleItem _ value = value

type WipKinematicAnalysisDefinition = Domain.KinematicAnalysisDefinition
renderKinematicAnalysisDefinition :: Span.RenderedStrings -> WipKinematicAnalysisDefinition -> Domain.KinematicAnalysisDefinition
renderKinematicAnalysisDefinition _ value = value

type WipKinematicFrameBackground = Domain.KinematicFrameBackground
renderKinematicFrameBackground :: Span.RenderedStrings -> WipKinematicFrameBackground -> Domain.KinematicFrameBackground
renderKinematicFrameBackground _ value = value

type WipKinematicResult = Domain.KinematicResult
renderKinematicResult :: Span.RenderedStrings -> WipKinematicResult -> Domain.KinematicResult
renderKinematicResult _ value = value

type WipKnotType = Domain.KnotType
renderKnotType :: Span.RenderedStrings -> WipKnotType -> Domain.KnotType
renderKnotType _ value = value

type WipLanguageItem = Domain.LanguageItem
renderLanguageItem :: Span.RenderedStrings -> WipLanguageItem -> Domain.LanguageItem
renderLanguageItem _ value = value

type WipLayeredItem = Domain.LayeredItem
renderLayeredItem :: Span.RenderedStrings -> WipLayeredItem -> Domain.LayeredItem
renderLayeredItem _ value = value

type WipLimitCondition = Domain.LimitCondition
renderLimitCondition :: Span.RenderedStrings -> WipLimitCondition -> Domain.LimitCondition
renderLimitCondition _ value = value

type WipMarkerSelect = Domain.MarkerSelect
renderMarkerSelect :: Span.RenderedStrings -> WipMarkerSelect -> Domain.MarkerSelect
renderMarkerSelect _ value = value

type WipMarkerType = Domain.MarkerType
renderMarkerType :: Span.RenderedStrings -> WipMarkerType -> Domain.MarkerType
renderMarkerType _ value = value

data WipMeasureValue
  = WipMeasureValueAmountOfSubstanceMeasure
      { measureValueAmountOfSubstanceMeasureValue :: !(Domain.AmountOfSubstanceMeasure)
      }
  | WipMeasureValueAreaMeasure
      { measureValueAreaMeasureValue :: !(Domain.AreaMeasure)
      }
  | WipMeasureValueCelsiusTemperatureMeasure
      { measureValueCelsiusTemperatureMeasureValue :: !(Domain.CelsiusTemperatureMeasure)
      }
  | WipMeasureValueContextDependentMeasure
      { measureValueContextDependentMeasureValue :: !(Domain.ContextDependentMeasure)
      }
  | WipMeasureValueCountMeasure
      { measureValueCountMeasureValue :: !(Domain.CountMeasure)
      }
  | WipMeasureValueDescriptiveMeasure
      { measureValueDescriptiveMeasureValue :: !(WipDescriptiveMeasure)
      }
  | WipMeasureValueElectricCurrentMeasure
      { measureValueElectricCurrentMeasureValue :: !(Domain.ElectricCurrentMeasure)
      }
  | WipMeasureValueLengthMeasure
      { measureValueLengthMeasureValue :: !(Domain.LengthMeasure)
      }
  | WipMeasureValueLuminousIntensityMeasure
      { measureValueLuminousIntensityMeasureValue :: !(Domain.LuminousIntensityMeasure)
      }
  | WipMeasureValueMassMeasure
      { measureValueMassMeasureValue :: !(Domain.MassMeasure)
      }
  | WipMeasureValueNumericMeasure
      { measureValueNumericMeasureValue :: !(Domain.NumericMeasure)
      }
  | WipMeasureValueNonNegativeLengthMeasure
      { measureValueNonNegativeLengthMeasureValue :: !(Domain.NonNegativeLengthMeasure)
      }
  | WipMeasureValueParameterValue
      { measureValueParameterValueValue :: !(Domain.ParameterValue)
      }
  | WipMeasureValuePlaneAngleMeasure
      { measureValuePlaneAngleMeasureValue :: !(Domain.PlaneAngleMeasure)
      }
  | WipMeasureValuePositiveLengthMeasure
      { measureValuePositiveLengthMeasureValue :: !(Domain.PositiveLengthMeasure)
      }
  | WipMeasureValuePositivePlaneAngleMeasure
      { measureValuePositivePlaneAngleMeasureValue :: !(Domain.PositivePlaneAngleMeasure)
      }
  | WipMeasureValuePositiveRatioMeasure
      { measureValuePositiveRatioMeasureValue :: !(Domain.PositiveRatioMeasure)
      }
  | WipMeasureValueRatioMeasure
      { measureValueRatioMeasureValue :: !(Domain.RatioMeasure)
      }
  | WipMeasureValueSolidAngleMeasure
      { measureValueSolidAngleMeasureValue :: !(Domain.SolidAngleMeasure)
      }
  | WipMeasureValueThermodynamicTemperatureMeasure
      { measureValueThermodynamicTemperatureMeasureValue :: !(Domain.ThermodynamicTemperatureMeasure)
      }
  | WipMeasureValueTimeMeasure
      { measureValueTimeMeasureValue :: !(Domain.TimeMeasure)
      }
  | WipMeasureValueVolumeMeasure
      { measureValueVolumeMeasureValue :: !(Domain.VolumeMeasure)
      }

renderMeasureValue :: Span.RenderedStrings -> WipMeasureValue -> Domain.MeasureValue
renderMeasureValue _ (WipMeasureValueAmountOfSubstanceMeasure field_value) =
  Domain.MeasureValueAmountOfSubstanceMeasure (field_value)
renderMeasureValue _ (WipMeasureValueAreaMeasure field_value) =
  Domain.MeasureValueAreaMeasure (field_value)
renderMeasureValue _ (WipMeasureValueCelsiusTemperatureMeasure field_value) =
  Domain.MeasureValueCelsiusTemperatureMeasure (field_value)
renderMeasureValue _ (WipMeasureValueContextDependentMeasure field_value) =
  Domain.MeasureValueContextDependentMeasure (field_value)
renderMeasureValue _ (WipMeasureValueCountMeasure field_value) =
  Domain.MeasureValueCountMeasure (field_value)
renderMeasureValue strings (WipMeasureValueDescriptiveMeasure field_value) =
  Domain.MeasureValueDescriptiveMeasure (renderDescriptiveMeasure strings field_value)
renderMeasureValue _ (WipMeasureValueElectricCurrentMeasure field_value) =
  Domain.MeasureValueElectricCurrentMeasure (field_value)
renderMeasureValue _ (WipMeasureValueLengthMeasure field_value) =
  Domain.MeasureValueLengthMeasure (field_value)
renderMeasureValue _ (WipMeasureValueLuminousIntensityMeasure field_value) =
  Domain.MeasureValueLuminousIntensityMeasure (field_value)
renderMeasureValue _ (WipMeasureValueMassMeasure field_value) =
  Domain.MeasureValueMassMeasure (field_value)
renderMeasureValue _ (WipMeasureValueNumericMeasure field_value) =
  Domain.MeasureValueNumericMeasure (field_value)
renderMeasureValue _ (WipMeasureValueNonNegativeLengthMeasure field_value) =
  Domain.MeasureValueNonNegativeLengthMeasure (field_value)
renderMeasureValue _ (WipMeasureValueParameterValue field_value) =
  Domain.MeasureValueParameterValue (field_value)
renderMeasureValue _ (WipMeasureValuePlaneAngleMeasure field_value) =
  Domain.MeasureValuePlaneAngleMeasure (field_value)
renderMeasureValue _ (WipMeasureValuePositiveLengthMeasure field_value) =
  Domain.MeasureValuePositiveLengthMeasure (field_value)
renderMeasureValue _ (WipMeasureValuePositivePlaneAngleMeasure field_value) =
  Domain.MeasureValuePositivePlaneAngleMeasure (field_value)
renderMeasureValue _ (WipMeasureValuePositiveRatioMeasure field_value) =
  Domain.MeasureValuePositiveRatioMeasure (field_value)
renderMeasureValue _ (WipMeasureValueRatioMeasure field_value) =
  Domain.MeasureValueRatioMeasure (field_value)
renderMeasureValue _ (WipMeasureValueSolidAngleMeasure field_value) =
  Domain.MeasureValueSolidAngleMeasure (field_value)
renderMeasureValue _ (WipMeasureValueThermodynamicTemperatureMeasure field_value) =
  Domain.MeasureValueThermodynamicTemperatureMeasure (field_value)
renderMeasureValue _ (WipMeasureValueTimeMeasure field_value) =
  Domain.MeasureValueTimeMeasure (field_value)
renderMeasureValue _ (WipMeasureValueVolumeMeasure field_value) =
  Domain.MeasureValueVolumeMeasure (field_value)

type WipMotionParameterMeasure = Domain.MotionParameterMeasure
renderMotionParameterMeasure :: Span.RenderedStrings -> WipMotionParameterMeasure -> Domain.MotionParameterMeasure
renderMotionParameterMeasure _ value = value

type WipMultiLanguageAttributeItem = Domain.MultiLanguageAttributeItem
renderMultiLanguageAttributeItem :: Span.RenderedStrings -> WipMultiLanguageAttributeItem -> Domain.MultiLanguageAttributeItem
renderMultiLanguageAttributeItem _ value = value

type WipNameAttributeSelect = Domain.NameAttributeSelect
renderNameAttributeSelect :: Span.RenderedStrings -> WipNameAttributeSelect -> Domain.NameAttributeSelect
renderNameAttributeSelect _ value = value

type WipNameItem = Domain.NameItem
renderNameItem :: Span.RenderedStrings -> WipNameItem -> Domain.NameItem
renderNameItem _ value = value

type WipNullStyle = Domain.NullStyle
renderNullStyle :: Span.RenderedStrings -> WipNullStyle -> Domain.NullStyle
renderNullStyle _ value = value

type WipOrganizationItem = Domain.OrganizationItem
renderOrganizationItem :: Span.RenderedStrings -> WipOrganizationItem -> Domain.OrganizationItem
renderOrganizationItem _ value = value

type WipOrganizationalProjectItem = Domain.OrganizationalProjectItem
renderOrganizationalProjectItem :: Span.RenderedStrings -> WipOrganizationalProjectItem -> Domain.OrganizationalProjectItem
renderOrganizationalProjectItem _ value = value

type WipPcurveOrSurface = Domain.PcurveOrSurface
renderPcurveOrSurface :: Span.RenderedStrings -> WipPcurveOrSurface -> Domain.PcurveOrSurface
renderPcurveOrSurface _ value = value

type WipPersonAndOrganizationItem = Domain.PersonAndOrganizationItem
renderPersonAndOrganizationItem :: Span.RenderedStrings -> WipPersonAndOrganizationItem -> Domain.PersonAndOrganizationItem
renderPersonAndOrganizationItem _ value = value

type WipPersonOrganizationSelect = Domain.PersonOrganizationSelect
renderPersonOrganizationSelect :: Span.RenderedStrings -> WipPersonOrganizationSelect -> Domain.PersonOrganizationSelect
renderPersonOrganizationSelect _ value = value

type WipPlaneOrPlanarBox = Domain.PlaneOrPlanarBox
renderPlaneOrPlanarBox :: Span.RenderedStrings -> WipPlaneOrPlanarBox -> Domain.PlaneOrPlanarBox
renderPlaneOrPlanarBox _ value = value

type WipPreferredSurfaceCurveRepresentation = Domain.PreferredSurfaceCurveRepresentation
renderPreferredSurfaceCurveRepresentation :: Span.RenderedStrings -> WipPreferredSurfaceCurveRepresentation -> Domain.PreferredSurfaceCurveRepresentation
renderPreferredSurfaceCurveRepresentation _ value = value

type WipPresentationRepresentationSelect = Domain.PresentationRepresentationSelect
renderPresentationRepresentationSelect :: Span.RenderedStrings -> WipPresentationRepresentationSelect -> Domain.PresentationRepresentationSelect
renderPresentationRepresentationSelect _ value = value

type WipPresentationSizeAssignmentSelect = Domain.PresentationSizeAssignmentSelect
renderPresentationSizeAssignmentSelect :: Span.RenderedStrings -> WipPresentationSizeAssignmentSelect -> Domain.PresentationSizeAssignmentSelect
renderPresentationSizeAssignmentSelect _ value = value

type WipPresentationStyleSelect = Domain.PresentationStyleSelect
renderPresentationStyleSelect :: Span.RenderedStrings -> WipPresentationStyleSelect -> Domain.PresentationStyleSelect
renderPresentationStyleSelect _ value = value

type WipPresentedItemSelect = Domain.PresentedItemSelect
renderPresentedItemSelect :: Span.RenderedStrings -> WipPresentedItemSelect -> Domain.PresentedItemSelect
renderPresentedItemSelect _ value = value

type WipProductOrFormationOrDefinition = Domain.ProductOrFormationOrDefinition
renderProductOrFormationOrDefinition :: Span.RenderedStrings -> WipProductOrFormationOrDefinition -> Domain.ProductOrFormationOrDefinition
renderProductOrFormationOrDefinition _ value = value

type WipProductOrPresentationSpace = Domain.ProductOrPresentationSpace
renderProductOrPresentationSpace :: Span.RenderedStrings -> WipProductOrPresentationSpace -> Domain.ProductOrPresentationSpace
renderProductOrPresentationSpace _ value = value

type WipPropertyOrShapeSelect = Domain.PropertyOrShapeSelect
renderPropertyOrShapeSelect :: Span.RenderedStrings -> WipPropertyOrShapeSelect -> Domain.PropertyOrShapeSelect
renderPropertyOrShapeSelect _ value = value

type WipRenderingPropertiesSelect = Domain.RenderingPropertiesSelect
renderRenderingPropertiesSelect :: Span.RenderedStrings -> WipRenderingPropertiesSelect -> Domain.RenderingPropertiesSelect
renderRenderingPropertiesSelect _ value = value

type WipRepresentedDefinition = Domain.RepresentedDefinition
renderRepresentedDefinition :: Span.RenderedStrings -> WipRepresentedDefinition -> Domain.RepresentedDefinition
renderRepresentedDefinition _ value = value

type WipReversibleTopology = Domain.ReversibleTopology
renderReversibleTopology :: Span.RenderedStrings -> WipReversibleTopology -> Domain.ReversibleTopology
renderReversibleTopology _ value = value

type WipReversibleTopologyItem = Domain.ReversibleTopologyItem
renderReversibleTopologyItem :: Span.RenderedStrings -> WipReversibleTopologyItem -> Domain.ReversibleTopologyItem
renderReversibleTopologyItem _ value = value

type WipRigidPlacement = Domain.RigidPlacement
renderRigidPlacement :: Span.RenderedStrings -> WipRigidPlacement -> Domain.RigidPlacement
renderRigidPlacement _ value = value

type WipRoleSelect = Domain.RoleSelect
renderRoleSelect :: Span.RenderedStrings -> WipRoleSelect -> Domain.RoleSelect
renderRoleSelect _ value = value

type WipRotationalRangeMeasure = Domain.RotationalRangeMeasure
renderRotationalRangeMeasure :: Span.RenderedStrings -> WipRotationalRangeMeasure -> Domain.RotationalRangeMeasure
renderRotationalRangeMeasure _ value = value

type WipSecurityClassificationItem = Domain.SecurityClassificationItem
renderSecurityClassificationItem :: Span.RenderedStrings -> WipSecurityClassificationItem -> Domain.SecurityClassificationItem
renderSecurityClassificationItem _ value = value

type WipShadingCurveMethod = Domain.ShadingCurveMethod
renderShadingCurveMethod :: Span.RenderedStrings -> WipShadingCurveMethod -> Domain.ShadingCurveMethod
renderShadingCurveMethod _ value = value

type WipShadingSurfaceMethod = Domain.ShadingSurfaceMethod
renderShadingSurfaceMethod :: Span.RenderedStrings -> WipShadingSurfaceMethod -> Domain.ShadingSurfaceMethod
renderShadingSurfaceMethod _ value = value

type WipShapeDefinition = Domain.ShapeDefinition
renderShapeDefinition :: Span.RenderedStrings -> WipShapeDefinition -> Domain.ShapeDefinition
renderShapeDefinition _ value = value

type WipShell = Domain.Shell
renderShell :: Span.RenderedStrings -> WipShell -> Domain.Shell
renderShell _ value = value

type WipSiPrefix = Domain.SiPrefix
renderSiPrefix :: Span.RenderedStrings -> WipSiPrefix -> Domain.SiPrefix
renderSiPrefix _ value = value

type WipSiUnitName = Domain.SiUnitName
renderSiUnitName :: Span.RenderedStrings -> WipSiUnitName -> Domain.SiUnitName
renderSiUnitName _ value = value

data WipSizeSelect
  = WipSizeSelectReference
      { sizeSelectReferenceValue :: !(M.Ref (Domain.SizeSelect))
      }
  | WipSizeSelectPositiveLengthMeasure
      { sizeSelectPositiveLengthMeasureValue :: !(Domain.PositiveLengthMeasure)
      }
  | WipSizeSelectMeasureWithUnit
      { sizeSelectMeasureWithUnitValue :: !(M.Ref (Domain.MeasureWithUnit))
      }
  | WipSizeSelectDescriptiveMeasure
      { sizeSelectDescriptiveMeasureValue :: !(WipDescriptiveMeasure)
      }

renderSizeSelect :: Span.RenderedStrings -> WipSizeSelect -> Domain.SizeSelect
renderSizeSelect _ (WipSizeSelectReference field_value) =
  Domain.SizeSelectReference (field_value)
renderSizeSelect _ (WipSizeSelectPositiveLengthMeasure field_value) =
  Domain.SizeSelectPositiveLengthMeasure (field_value)
renderSizeSelect _ (WipSizeSelectMeasureWithUnit field_value) =
  Domain.SizeSelectMeasureWithUnit (field_value)
renderSizeSelect strings (WipSizeSelectDescriptiveMeasure field_value) =
  Domain.SizeSelectDescriptiveMeasure (renderDescriptiveMeasure strings field_value)

type WipSource = Domain.Source
renderSource :: Span.RenderedStrings -> WipSource -> Domain.Source
renderSource _ value = value

data WipSourceItem
  = WipSourceItemIdentifier
      { sourceItemIdentifierValue :: !(WipIdentifier)
      }

renderSourceItem :: Span.RenderedStrings -> WipSourceItem -> Domain.SourceItem
renderSourceItem strings (WipSourceItemIdentifier field_value) =
  Domain.SourceItemIdentifier (renderIdentifier strings field_value)

type WipSpatialRotation = Domain.SpatialRotation
renderSpatialRotation :: Span.RenderedStrings -> WipSpatialRotation -> Domain.SpatialRotation
renderSpatialRotation _ value = value

type WipSpecifiedItem = Domain.SpecifiedItem
renderSpecifiedItem :: Span.RenderedStrings -> WipSpecifiedItem -> Domain.SpecifiedItem
renderSpecifiedItem _ value = value

type WipStyleContextSelect = Domain.StyleContextSelect
renderStyleContextSelect :: Span.RenderedStrings -> WipStyleContextSelect -> Domain.StyleContextSelect
renderStyleContextSelect _ value = value

type WipSupportedItem = Domain.SupportedItem
renderSupportedItem :: Span.RenderedStrings -> WipSupportedItem -> Domain.SupportedItem
renderSupportedItem _ value = value

type WipSurfaceSide = Domain.SurfaceSide
renderSurfaceSide :: Span.RenderedStrings -> WipSurfaceSide -> Domain.SurfaceSide
renderSurfaceSide _ value = value

type WipSurfaceSideStyleSelect = Domain.SurfaceSideStyleSelect
renderSurfaceSideStyleSelect :: Span.RenderedStrings -> WipSurfaceSideStyleSelect -> Domain.SurfaceSideStyleSelect
renderSurfaceSideStyleSelect _ value = value

type WipSurfaceStyleElementSelect = Domain.SurfaceStyleElementSelect
renderSurfaceStyleElementSelect :: Span.RenderedStrings -> WipSurfaceStyleElementSelect -> Domain.SurfaceStyleElementSelect
renderSurfaceStyleElementSelect _ value = value

type WipSymbolStyleSelect = Domain.SymbolStyleSelect
renderSymbolStyleSelect :: Span.RenderedStrings -> WipSymbolStyleSelect -> Domain.SymbolStyleSelect
renderSymbolStyleSelect _ value = value

type WipTextOrCharacter = Domain.TextOrCharacter
renderTextOrCharacter :: Span.RenderedStrings -> WipTextOrCharacter -> Domain.TextOrCharacter
renderTextOrCharacter _ value = value

type WipTextPath = Domain.TextPath
renderTextPath :: Span.RenderedStrings -> WipTextPath -> Domain.TextPath
renderTextPath _ value = value

type WipTextStringRepresentationItem = Domain.TextStringRepresentationItem
renderTextStringRepresentationItem :: Span.RenderedStrings -> WipTextStringRepresentationItem -> Domain.TextStringRepresentationItem
renderTextStringRepresentationItem _ value = value

type WipTimeIntervalItem = Domain.TimeIntervalItem
renderTimeIntervalItem :: Span.RenderedStrings -> WipTimeIntervalItem -> Domain.TimeIntervalItem
renderTimeIntervalItem _ value = value

type WipToleranceDeviationSelect = Domain.ToleranceDeviationSelect
renderToleranceDeviationSelect :: Span.RenderedStrings -> WipToleranceDeviationSelect -> Domain.ToleranceDeviationSelect
renderToleranceDeviationSelect _ value = value

type WipToleranceMethodDefinition = Domain.ToleranceMethodDefinition
renderToleranceMethodDefinition :: Span.RenderedStrings -> WipToleranceMethodDefinition -> Domain.ToleranceMethodDefinition
renderToleranceMethodDefinition _ value = value

type WipToleranceParameterSelect = Domain.ToleranceParameterSelect
renderToleranceParameterSelect :: Span.RenderedStrings -> WipToleranceParameterSelect -> Domain.ToleranceParameterSelect
renderToleranceParameterSelect _ value = value

type WipToleranceSelect = Domain.ToleranceSelect
renderToleranceSelect :: Span.RenderedStrings -> WipToleranceSelect -> Domain.ToleranceSelect
renderToleranceSelect _ value = value

type WipTransformation = Domain.Transformation
renderTransformation :: Span.RenderedStrings -> WipTransformation -> Domain.Transformation
renderTransformation _ value = value

type WipTransitionCode = Domain.TransitionCode
renderTransitionCode :: Span.RenderedStrings -> WipTransitionCode -> Domain.TransitionCode
renderTransitionCode _ value = value

type WipTranslationalRangeMeasure = Domain.TranslationalRangeMeasure
renderTranslationalRangeMeasure :: Span.RenderedStrings -> WipTranslationalRangeMeasure -> Domain.TranslationalRangeMeasure
renderTranslationalRangeMeasure _ value = value

type WipTrimmingPreference = Domain.TrimmingPreference
renderTrimmingPreference :: Span.RenderedStrings -> WipTrimmingPreference -> Domain.TrimmingPreference
renderTrimmingPreference _ value = value

type WipTrimmingSelect = Domain.TrimmingSelect
renderTrimmingSelect :: Span.RenderedStrings -> WipTrimmingSelect -> Domain.TrimmingSelect
renderTrimmingSelect _ value = value

type WipUnit = Domain.Unit
renderUnit :: Span.RenderedStrings -> WipUnit -> Domain.Unit
renderUnit _ value = value

type WipUnlimitedRange = Domain.UnlimitedRange
renderUnlimitedRange :: Span.RenderedStrings -> WipUnlimitedRange -> Domain.UnlimitedRange
renderUnlimitedRange _ value = value

type WipValueQualifier = Domain.ValueQualifier
renderValueQualifier :: Span.RenderedStrings -> WipValueQualifier -> Domain.ValueQualifier
renderValueQualifier _ value = value

type WipVectorOrDirection = Domain.VectorOrDirection
renderVectorOrDirection :: Span.RenderedStrings -> WipVectorOrDirection -> Domain.VectorOrDirection
renderVectorOrDirection _ value = value

type WipYprEnumeration = Domain.YprEnumeration
renderYprEnumeration :: Span.RenderedStrings -> WipYprEnumeration -> Domain.YprEnumeration
renderYprEnumeration _ value = value

type WipAbsFunction = Domain.AbsFunction
renderAbsFunction :: Span.RenderedStrings -> WipAbsFunction -> Domain.AbsFunction
renderAbsFunction _ value = value

type WipAcosFunction = Domain.AcosFunction
renderAcosFunction :: Span.RenderedStrings -> WipAcosFunction -> Domain.AcosFunction
renderAcosFunction _ value = value

data WipAction
  = WipAction
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderAction :: Span.RenderedStrings -> WipAction -> Domain.Action
renderAction strings (WipAction field_name field_description field_chosenMethod) =
  Domain.Action (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

type WipActionAssignment = Domain.ActionAssignment
renderActionAssignment :: Span.RenderedStrings -> WipActionAssignment -> Domain.ActionAssignment
renderActionAssignment _ value = value

data WipActionDirective
  = WipActionDirective
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , analysis :: !(WipText)
      , comment :: !(WipText)
      , requests :: !(A.PrimArray (M.Ref (Domain.VersionedActionRequest)))
      }

renderActionDirective :: Span.RenderedStrings -> WipActionDirective -> Domain.ActionDirective
renderActionDirective strings (WipActionDirective field_name field_description field_analysis field_comment field_requests) =
  Domain.ActionDirective (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderText strings field_analysis) (renderText strings field_comment) (field_requests)

data WipActionMethod
  = WipActionMethod
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , consequence :: !(WipText)
      , purpose :: !(WipText)
      }

renderActionMethod :: Span.RenderedStrings -> WipActionMethod -> Domain.ActionMethod
renderActionMethod strings (WipActionMethod field_name field_description field_consequence field_purpose) =
  Domain.ActionMethod (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderText strings field_consequence) (renderText strings field_purpose)

data WipActionMethodRelationship
  = WipActionMethodRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingMethod :: !(M.Ref (Domain.ActionMethod))
      , relatedMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderActionMethodRelationship :: Span.RenderedStrings -> WipActionMethodRelationship -> Domain.ActionMethodRelationship
renderActionMethodRelationship strings (WipActionMethodRelationship field_name field_description field_relatingMethod field_relatedMethod) =
  Domain.ActionMethodRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingMethod) (field_relatedMethod)

data WipActionProperty
  = WipActionProperty
      { name :: !(WipLabel)
      , description :: !(WipText)
      , definition :: !(Domain.CharacterizedActionDefinition)
      }

renderActionProperty :: Span.RenderedStrings -> WipActionProperty -> Domain.ActionProperty
renderActionProperty strings (WipActionProperty field_name field_description field_definition) =
  Domain.ActionProperty (renderLabel strings field_name) (renderText strings field_description) (field_definition)

data WipActionPropertyRepresentation
  = WipActionPropertyRepresentation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , property :: !(M.Ref (Domain.ActionProperty))
      , representation :: !(M.Ref (Domain.Representation))
      }

renderActionPropertyRepresentation :: Span.RenderedStrings -> WipActionPropertyRepresentation -> Domain.ActionPropertyRepresentation
renderActionPropertyRepresentation strings (WipActionPropertyRepresentation field_name field_description field_property field_representation) =
  Domain.ActionPropertyRepresentation (renderLabel strings field_name) (renderText strings field_description) (field_property) (field_representation)

data WipActionRelationship
  = WipActionRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingAction :: !(M.Ref (Domain.Action))
      , relatedAction :: !(M.Ref (Domain.Action))
      }

renderActionRelationship :: Span.RenderedStrings -> WipActionRelationship -> Domain.ActionRelationship
renderActionRelationship strings (WipActionRelationship field_name field_description field_relatingAction field_relatedAction) =
  Domain.ActionRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingAction) (field_relatedAction)

type WipActionRequestAssignment = Domain.ActionRequestAssignment
renderActionRequestAssignment :: Span.RenderedStrings -> WipActionRequestAssignment -> Domain.ActionRequestAssignment
renderActionRequestAssignment _ value = value

type WipActionRequestSolution = Domain.ActionRequestSolution
renderActionRequestSolution :: Span.RenderedStrings -> WipActionRequestSolution -> Domain.ActionRequestSolution
renderActionRequestSolution _ value = value

data WipActionRequestStatus
  = WipActionRequestStatus
      { status :: !(WipLabel)
      , assignedRequest :: !(M.Ref (Domain.VersionedActionRequest))
      }

renderActionRequestStatus :: Span.RenderedStrings -> WipActionRequestStatus -> Domain.ActionRequestStatus
renderActionRequestStatus strings (WipActionRequestStatus field_status field_assignedRequest) =
  Domain.ActionRequestStatus (renderLabel strings field_status) (field_assignedRequest)

data WipActionResource
  = WipActionResource
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , usage :: !(S.SmallArray (Domain.SupportedItem))
      , kind :: !(M.Ref (Domain.ActionResourceType))
      }

renderActionResource :: Span.RenderedStrings -> WipActionResource -> Domain.ActionResource
renderActionResource strings (WipActionResource field_name field_description field_usage field_kind) =
  Domain.ActionResource (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_usage) (field_kind)

data WipActionResourceRequirement
  = WipActionResourceRequirement
      { name :: !(WipLabel)
      , description :: !(WipText)
      , kind :: !(M.Ref (Domain.ResourceRequirementType))
      , operations :: !(S.SmallArray (Domain.CharacterizedActionDefinition))
      }

renderActionResourceRequirement :: Span.RenderedStrings -> WipActionResourceRequirement -> Domain.ActionResourceRequirement
renderActionResourceRequirement strings (WipActionResourceRequirement field_name field_description field_kind field_operations) =
  Domain.ActionResourceRequirement (renderLabel strings field_name) (renderText strings field_description) (field_kind) (field_operations)

data WipActionResourceType
  = WipActionResourceType
      { name :: !(WipLabel)
      }

renderActionResourceType :: Span.RenderedStrings -> WipActionResourceType -> Domain.ActionResourceType
renderActionResourceType strings (WipActionResourceType field_name) =
  Domain.ActionResourceType (renderLabel strings field_name)

data WipActionStatus
  = WipActionStatus
      { status :: !(WipLabel)
      , assignedAction :: !(M.Ref (Domain.ExecutedAction))
      }

renderActionStatus :: Span.RenderedStrings -> WipActionStatus -> Domain.ActionStatus
renderActionStatus strings (WipActionStatus field_status field_assignedAction) =
  Domain.ActionStatus (renderLabel strings field_status) (field_assignedAction)

data WipAddress
  = WipAddress
      { internalLocation :: !(P.Maybe (WipLabel))
      , streetNumber :: !(P.Maybe (WipLabel))
      , street :: !(P.Maybe (WipLabel))
      , postalBox :: !(P.Maybe (WipLabel))
      , town :: !(P.Maybe (WipLabel))
      , region :: !(P.Maybe (WipLabel))
      , postalCode :: !(P.Maybe (WipLabel))
      , country :: !(P.Maybe (WipLabel))
      , facsimileNumber :: !(P.Maybe (WipLabel))
      , telephoneNumber :: !(P.Maybe (WipLabel))
      , electronicMailAddress :: !(P.Maybe (WipLabel))
      , telexNumber :: !(P.Maybe (WipLabel))
      }

renderAddress :: Span.RenderedStrings -> WipAddress -> Domain.Address
renderAddress strings (WipAddress field_internalLocation field_streetNumber field_street field_postalBox field_town field_region field_postalCode field_country field_facsimileNumber field_telephoneNumber field_electronicMailAddress field_telexNumber) =
  Domain.Address (case field_internalLocation of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_streetNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_street of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalBox of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_town of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_region of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalCode of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_country of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_facsimileNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telephoneNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_electronicMailAddress of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telexNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

data WipAdvancedBrepShapeRepresentation
  = WipAdvancedBrepShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderAdvancedBrepShapeRepresentation :: Span.RenderedStrings -> WipAdvancedBrepShapeRepresentation -> Domain.AdvancedBrepShapeRepresentation
renderAdvancedBrepShapeRepresentation strings (WipAdvancedBrepShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.AdvancedBrepShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipAdvancedFace
  = WipAdvancedFace
      { name :: !(WipLabel)
      , bounds :: !(A.PrimArray (M.Ref (Domain.FaceBound)))
      , faceGeometry :: !(M.Ref (Domain.Surface))
      , sameSense :: !(P.Bool)
      }

renderAdvancedFace :: Span.RenderedStrings -> WipAdvancedFace -> Domain.AdvancedFace
renderAdvancedFace strings (WipAdvancedFace field_name field_bounds field_faceGeometry field_sameSense) =
  Domain.AdvancedFace (renderLabel strings field_name) (field_bounds) (field_faceGeometry) (field_sameSense)

data WipAlternateProductRelationship
  = WipAlternateProductRelationship
      { name :: !(WipLabel)
      , definition :: !(P.Maybe (WipText))
      , alternate :: !(M.Ref (Domain.Product))
      , base :: !(M.Ref (Domain.Product))
      , basis :: !(WipText)
      }

renderAlternateProductRelationship :: Span.RenderedStrings -> WipAlternateProductRelationship -> Domain.AlternateProductRelationship
renderAlternateProductRelationship strings (WipAlternateProductRelationship field_name field_definition field_alternate field_base field_basis) =
  Domain.AlternateProductRelationship (renderLabel strings field_name) (case field_definition of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_alternate) (field_base) (renderText strings field_basis)

data WipAmountOfSubstanceMeasureWithUnit
  = WipAmountOfSubstanceMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderAmountOfSubstanceMeasureWithUnit :: Span.RenderedStrings -> WipAmountOfSubstanceMeasureWithUnit -> Domain.AmountOfSubstanceMeasureWithUnit
renderAmountOfSubstanceMeasureWithUnit strings (WipAmountOfSubstanceMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.AmountOfSubstanceMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipAmountOfSubstanceUnit = Domain.AmountOfSubstanceUnit
renderAmountOfSubstanceUnit :: Span.RenderedStrings -> WipAmountOfSubstanceUnit -> Domain.AmountOfSubstanceUnit
renderAmountOfSubstanceUnit _ value = value

type WipAndExpression = Domain.AndExpression
renderAndExpression :: Span.RenderedStrings -> WipAndExpression -> Domain.AndExpression
renderAndExpression _ value = value

data WipAngularDimension
  = WipAngularDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderAngularDimension :: Span.RenderedStrings -> WipAngularDimension -> Domain.AngularDimension
renderAngularDimension strings (WipAngularDimension field_name field_contents) =
  Domain.AngularDimension (renderLabel strings field_name) (field_contents)

data WipAngularLocation
  = WipAngularLocation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , angleSelection :: !(Domain.AngleRelator)
      }

renderAngularLocation :: Span.RenderedStrings -> WipAngularLocation -> Domain.AngularLocation
renderAngularLocation strings (WipAngularLocation field_name field_description field_relatingShapeAspect field_relatedShapeAspect field_angleSelection) =
  Domain.AngularLocation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect) (field_angleSelection)

data WipAngularSize
  = WipAngularSize
      { appliesTo :: !(M.Ref (Domain.ShapeAspect))
      , name :: !(WipLabel)
      , angleSelection :: !(Domain.AngleRelator)
      }

renderAngularSize :: Span.RenderedStrings -> WipAngularSize -> Domain.AngularSize
renderAngularSize strings (WipAngularSize field_appliesTo field_name field_angleSelection) =
  Domain.AngularSize (field_appliesTo) (renderLabel strings field_name) (field_angleSelection)

data WipAngularityTolerance
  = WipAngularityTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderAngularityTolerance :: Span.RenderedStrings -> WipAngularityTolerance -> Domain.AngularityTolerance
renderAngularityTolerance strings (WipAngularityTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.AngularityTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipAnnotationCurveOccurrence
  = WipAnnotationCurveOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.Curve))
      }

renderAnnotationCurveOccurrence :: Span.RenderedStrings -> WipAnnotationCurveOccurrence -> Domain.AnnotationCurveOccurrence
renderAnnotationCurveOccurrence strings (WipAnnotationCurveOccurrence field_name field_styles field_item) =
  Domain.AnnotationCurveOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipAnnotationFillArea
  = WipAnnotationFillArea
      { name :: !(WipLabel)
      , boundaries :: !(A.PrimArray (M.Ref (Domain.Curve)))
      }

renderAnnotationFillArea :: Span.RenderedStrings -> WipAnnotationFillArea -> Domain.AnnotationFillArea
renderAnnotationFillArea strings (WipAnnotationFillArea field_name field_boundaries) =
  Domain.AnnotationFillArea (renderLabel strings field_name) (field_boundaries)

data WipAnnotationFillAreaOccurrence
  = WipAnnotationFillAreaOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.AnnotationFillArea))
      , fillStyleTarget :: !(M.Ref (Domain.Point))
      }

renderAnnotationFillAreaOccurrence :: Span.RenderedStrings -> WipAnnotationFillAreaOccurrence -> Domain.AnnotationFillAreaOccurrence
renderAnnotationFillAreaOccurrence strings (WipAnnotationFillAreaOccurrence field_name field_styles field_item field_fillStyleTarget) =
  Domain.AnnotationFillAreaOccurrence (renderLabel strings field_name) (field_styles) (field_item) (field_fillStyleTarget)

data WipAnnotationOccurrence
  = WipAnnotationOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      }

renderAnnotationOccurrence :: Span.RenderedStrings -> WipAnnotationOccurrence -> Domain.AnnotationOccurrence
renderAnnotationOccurrence strings (WipAnnotationOccurrence field_name field_styles field_item) =
  Domain.AnnotationOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipAnnotationOccurrenceAssociativity
  = WipAnnotationOccurrenceAssociativity
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      , relatedAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      }

renderAnnotationOccurrenceAssociativity :: Span.RenderedStrings -> WipAnnotationOccurrenceAssociativity -> Domain.AnnotationOccurrenceAssociativity
renderAnnotationOccurrenceAssociativity strings (WipAnnotationOccurrenceAssociativity field_name field_description field_relatingAnnotationOccurrence field_relatedAnnotationOccurrence) =
  Domain.AnnotationOccurrenceAssociativity (renderLabel strings field_name) (renderText strings field_description) (field_relatingAnnotationOccurrence) (field_relatedAnnotationOccurrence)

data WipAnnotationOccurrenceRelationship
  = WipAnnotationOccurrenceRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      , relatedAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      }

renderAnnotationOccurrenceRelationship :: Span.RenderedStrings -> WipAnnotationOccurrenceRelationship -> Domain.AnnotationOccurrenceRelationship
renderAnnotationOccurrenceRelationship strings (WipAnnotationOccurrenceRelationship field_name field_description field_relatingAnnotationOccurrence field_relatedAnnotationOccurrence) =
  Domain.AnnotationOccurrenceRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingAnnotationOccurrence) (field_relatedAnnotationOccurrence)

data WipAnnotationPlane
  = WipAnnotationPlane
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.PlaneOrPlanarBox)
      , elements :: !(P.Maybe (S.SmallArray (Domain.AnnotationPlaneElement)))
      }

renderAnnotationPlane :: Span.RenderedStrings -> WipAnnotationPlane -> Domain.AnnotationPlane
renderAnnotationPlane strings (WipAnnotationPlane field_name field_styles field_item field_elements) =
  Domain.AnnotationPlane (renderLabel strings field_name) (field_styles) (field_item) (field_elements)

data WipAnnotationSubfigureOccurrence
  = WipAnnotationSubfigureOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationSymbolOccurrenceItem)
      }

renderAnnotationSubfigureOccurrence :: Span.RenderedStrings -> WipAnnotationSubfigureOccurrence -> Domain.AnnotationSubfigureOccurrence
renderAnnotationSubfigureOccurrence strings (WipAnnotationSubfigureOccurrence field_name field_styles field_item) =
  Domain.AnnotationSubfigureOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipAnnotationSymbol
  = WipAnnotationSymbol
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.SymbolRepresentationMap))
      , mappingTarget :: !(M.Ref (Domain.SymbolTarget))
      }

renderAnnotationSymbol :: Span.RenderedStrings -> WipAnnotationSymbol -> Domain.AnnotationSymbol
renderAnnotationSymbol strings (WipAnnotationSymbol field_name field_mappingSource field_mappingTarget) =
  Domain.AnnotationSymbol (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipAnnotationSymbolOccurrence
  = WipAnnotationSymbolOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationSymbolOccurrenceItem)
      }

renderAnnotationSymbolOccurrence :: Span.RenderedStrings -> WipAnnotationSymbolOccurrence -> Domain.AnnotationSymbolOccurrence
renderAnnotationSymbolOccurrence strings (WipAnnotationSymbolOccurrence field_name field_styles field_item) =
  Domain.AnnotationSymbolOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipAnnotationText
  = WipAnnotationText
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.RepresentationMap))
      , mappingTarget :: !(Domain.Axis2Placement)
      }

renderAnnotationText :: Span.RenderedStrings -> WipAnnotationText -> Domain.AnnotationText
renderAnnotationText strings (WipAnnotationText field_name field_mappingSource field_mappingTarget) =
  Domain.AnnotationText (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipAnnotationTextCharacter
  = WipAnnotationTextCharacter
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.RepresentationMap))
      , mappingTarget :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      }

renderAnnotationTextCharacter :: Span.RenderedStrings -> WipAnnotationTextCharacter -> Domain.AnnotationTextCharacter
renderAnnotationTextCharacter strings (WipAnnotationTextCharacter field_name field_mappingSource field_mappingTarget field_alignment) =
  Domain.AnnotationTextCharacter (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget) (renderTextAlignment strings field_alignment)

data WipAnnotationTextOccurrence
  = WipAnnotationTextOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationTextOccurrenceItem)
      }

renderAnnotationTextOccurrence :: Span.RenderedStrings -> WipAnnotationTextOccurrence -> Domain.AnnotationTextOccurrence
renderAnnotationTextOccurrence strings (WipAnnotationTextOccurrence field_name field_styles field_item) =
  Domain.AnnotationTextOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipApex
  = WipApex
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderApex :: Span.RenderedStrings -> WipApex -> Domain.Apex
renderApex strings (WipApex field_name field_description field_ofShape field_productDefinitional) =
  Domain.Apex (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipApplicationContext
  = WipApplicationContext
      { application :: !(WipLabel)
      }

renderApplicationContext :: Span.RenderedStrings -> WipApplicationContext -> Domain.ApplicationContext
renderApplicationContext strings (WipApplicationContext field_application) =
  Domain.ApplicationContext (renderLabel strings field_application)

data WipApplicationContextElement
  = WipApplicationContextElement
      { name :: !(WipLabel)
      , frameOfReference :: !(M.Ref (Domain.ApplicationContext))
      }

renderApplicationContextElement :: Span.RenderedStrings -> WipApplicationContextElement -> Domain.ApplicationContextElement
renderApplicationContextElement strings (WipApplicationContextElement field_name field_frameOfReference) =
  Domain.ApplicationContextElement (renderLabel strings field_name) (field_frameOfReference)

data WipApplicationContextRelationship
  = WipApplicationContextRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingContext :: !(M.Ref (Domain.ApplicationContext))
      , relatedContext :: !(M.Ref (Domain.ApplicationContext))
      }

renderApplicationContextRelationship :: Span.RenderedStrings -> WipApplicationContextRelationship -> Domain.ApplicationContextRelationship
renderApplicationContextRelationship strings (WipApplicationContextRelationship field_name field_description field_relatingContext field_relatedContext) =
  Domain.ApplicationContextRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingContext) (field_relatedContext)

data WipApplicationProtocolDefinition
  = WipApplicationProtocolDefinition
      { status :: !(WipLabel)
      , applicationInterpretedModelSchemaName :: !(WipLabel)
      , applicationProtocolYear :: !(Domain.YearNumber)
      , application :: !(M.Ref (Domain.ApplicationContext))
      }

renderApplicationProtocolDefinition :: Span.RenderedStrings -> WipApplicationProtocolDefinition -> Domain.ApplicationProtocolDefinition
renderApplicationProtocolDefinition strings (WipApplicationProtocolDefinition field_status field_applicationInterpretedModelSchemaName field_applicationProtocolYear field_application) =
  Domain.ApplicationProtocolDefinition (renderLabel strings field_status) (renderLabel strings field_applicationInterpretedModelSchemaName) (field_applicationProtocolYear) (field_application)

type WipAppliedActionAssignment = Domain.AppliedActionAssignment
renderAppliedActionAssignment :: Span.RenderedStrings -> WipAppliedActionAssignment -> Domain.AppliedActionAssignment
renderAppliedActionAssignment _ value = value

type WipAppliedActionRequestAssignment = Domain.AppliedActionRequestAssignment
renderAppliedActionRequestAssignment :: Span.RenderedStrings -> WipAppliedActionRequestAssignment -> Domain.AppliedActionRequestAssignment
renderAppliedActionRequestAssignment _ value = value

type WipAppliedApprovalAssignment = Domain.AppliedApprovalAssignment
renderAppliedApprovalAssignment :: Span.RenderedStrings -> WipAppliedApprovalAssignment -> Domain.AppliedApprovalAssignment
renderAppliedApprovalAssignment _ value = value

data WipAppliedArea
  = WipAppliedArea
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderAppliedArea :: Span.RenderedStrings -> WipAppliedArea -> Domain.AppliedArea
renderAppliedArea strings (WipAppliedArea field_name field_description field_ofShape field_productDefinitional) =
  Domain.AppliedArea (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

type WipAppliedCertificationAssignment = Domain.AppliedCertificationAssignment
renderAppliedCertificationAssignment :: Span.RenderedStrings -> WipAppliedCertificationAssignment -> Domain.AppliedCertificationAssignment
renderAppliedCertificationAssignment _ value = value

type WipAppliedClassificationAssignment = Domain.AppliedClassificationAssignment
renderAppliedClassificationAssignment :: Span.RenderedStrings -> WipAppliedClassificationAssignment -> Domain.AppliedClassificationAssignment
renderAppliedClassificationAssignment _ value = value

type WipAppliedContractAssignment = Domain.AppliedContractAssignment
renderAppliedContractAssignment :: Span.RenderedStrings -> WipAppliedContractAssignment -> Domain.AppliedContractAssignment
renderAppliedContractAssignment _ value = value

type WipAppliedDateAndTimeAssignment = Domain.AppliedDateAndTimeAssignment
renderAppliedDateAndTimeAssignment :: Span.RenderedStrings -> WipAppliedDateAndTimeAssignment -> Domain.AppliedDateAndTimeAssignment
renderAppliedDateAndTimeAssignment _ value = value

type WipAppliedDateAssignment = Domain.AppliedDateAssignment
renderAppliedDateAssignment :: Span.RenderedStrings -> WipAppliedDateAssignment -> Domain.AppliedDateAssignment
renderAppliedDateAssignment _ value = value

data WipAppliedDocumentReference
  = WipAppliedDocumentReference
      { assignedDocument :: !(M.Ref (Domain.Document))
      , source :: !(WipLabel)
      , items :: !(S.SmallArray (Domain.DocumentReferenceItem))
      }

renderAppliedDocumentReference :: Span.RenderedStrings -> WipAppliedDocumentReference -> Domain.AppliedDocumentReference
renderAppliedDocumentReference strings (WipAppliedDocumentReference field_assignedDocument field_source field_items) =
  Domain.AppliedDocumentReference (field_assignedDocument) (renderLabel strings field_source) (field_items)

type WipAppliedDocumentUsageConstraintAssignment = Domain.AppliedDocumentUsageConstraintAssignment
renderAppliedDocumentUsageConstraintAssignment :: Span.RenderedStrings -> WipAppliedDocumentUsageConstraintAssignment -> Domain.AppliedDocumentUsageConstraintAssignment
renderAppliedDocumentUsageConstraintAssignment _ value = value

type WipAppliedEffectivityAssignment = Domain.AppliedEffectivityAssignment
renderAppliedEffectivityAssignment :: Span.RenderedStrings -> WipAppliedEffectivityAssignment -> Domain.AppliedEffectivityAssignment
renderAppliedEffectivityAssignment _ value = value

type WipAppliedEventOccurrenceAssignment = Domain.AppliedEventOccurrenceAssignment
renderAppliedEventOccurrenceAssignment :: Span.RenderedStrings -> WipAppliedEventOccurrenceAssignment -> Domain.AppliedEventOccurrenceAssignment
renderAppliedEventOccurrenceAssignment _ value = value

data WipAppliedExternalIdentificationAssignment
  = WipAppliedExternalIdentificationAssignment
      { assignedId :: !(WipIdentifier)
      , role_ :: !(M.Ref (Domain.IdentificationRole))
      , source :: !(M.Ref (Domain.ExternalSource))
      , items :: !(S.SmallArray (Domain.ExternalIdentificationItem))
      }

renderAppliedExternalIdentificationAssignment :: Span.RenderedStrings -> WipAppliedExternalIdentificationAssignment -> Domain.AppliedExternalIdentificationAssignment
renderAppliedExternalIdentificationAssignment strings (WipAppliedExternalIdentificationAssignment field_assignedId field_role_ field_source field_items) =
  Domain.AppliedExternalIdentificationAssignment (renderIdentifier strings field_assignedId) (field_role_) (field_source) (field_items)

type WipAppliedGroupAssignment = Domain.AppliedGroupAssignment
renderAppliedGroupAssignment :: Span.RenderedStrings -> WipAppliedGroupAssignment -> Domain.AppliedGroupAssignment
renderAppliedGroupAssignment _ value = value

data WipAppliedIdentificationAssignment
  = WipAppliedIdentificationAssignment
      { assignedId :: !(WipIdentifier)
      , role_ :: !(M.Ref (Domain.IdentificationRole))
      , items :: !(S.SmallArray (Domain.IdentificationItem))
      }

renderAppliedIdentificationAssignment :: Span.RenderedStrings -> WipAppliedIdentificationAssignment -> Domain.AppliedIdentificationAssignment
renderAppliedIdentificationAssignment strings (WipAppliedIdentificationAssignment field_assignedId field_role_ field_items) =
  Domain.AppliedIdentificationAssignment (renderIdentifier strings field_assignedId) (field_role_) (field_items)

type WipAppliedIneffectivityAssignment = Domain.AppliedIneffectivityAssignment
renderAppliedIneffectivityAssignment :: Span.RenderedStrings -> WipAppliedIneffectivityAssignment -> Domain.AppliedIneffectivityAssignment
renderAppliedIneffectivityAssignment _ value = value

data WipAppliedNameAssignment
  = WipAppliedNameAssignment
      { assignedName :: !(WipLabel)
      , items :: !(S.SmallArray (Domain.NameItem))
      }

renderAppliedNameAssignment :: Span.RenderedStrings -> WipAppliedNameAssignment -> Domain.AppliedNameAssignment
renderAppliedNameAssignment strings (WipAppliedNameAssignment field_assignedName field_items) =
  Domain.AppliedNameAssignment (renderLabel strings field_assignedName) (field_items)

type WipAppliedOrganizationAssignment = Domain.AppliedOrganizationAssignment
renderAppliedOrganizationAssignment :: Span.RenderedStrings -> WipAppliedOrganizationAssignment -> Domain.AppliedOrganizationAssignment
renderAppliedOrganizationAssignment _ value = value

type WipAppliedOrganizationalProjectAssignment = Domain.AppliedOrganizationalProjectAssignment
renderAppliedOrganizationalProjectAssignment :: Span.RenderedStrings -> WipAppliedOrganizationalProjectAssignment -> Domain.AppliedOrganizationalProjectAssignment
renderAppliedOrganizationalProjectAssignment _ value = value

type WipAppliedPersonAndOrganizationAssignment = Domain.AppliedPersonAndOrganizationAssignment
renderAppliedPersonAndOrganizationAssignment :: Span.RenderedStrings -> WipAppliedPersonAndOrganizationAssignment -> Domain.AppliedPersonAndOrganizationAssignment
renderAppliedPersonAndOrganizationAssignment _ value = value

type WipAppliedPresentedItem = Domain.AppliedPresentedItem
renderAppliedPresentedItem :: Span.RenderedStrings -> WipAppliedPresentedItem -> Domain.AppliedPresentedItem
renderAppliedPresentedItem _ value = value

type WipAppliedSecurityClassificationAssignment = Domain.AppliedSecurityClassificationAssignment
renderAppliedSecurityClassificationAssignment :: Span.RenderedStrings -> WipAppliedSecurityClassificationAssignment -> Domain.AppliedSecurityClassificationAssignment
renderAppliedSecurityClassificationAssignment _ value = value

type WipAppliedTimeIntervalAssignment = Domain.AppliedTimeIntervalAssignment
renderAppliedTimeIntervalAssignment :: Span.RenderedStrings -> WipAppliedTimeIntervalAssignment -> Domain.AppliedTimeIntervalAssignment
renderAppliedTimeIntervalAssignment _ value = value

data WipApproval
  = WipApproval
      { status :: !(M.Ref (Domain.ApprovalStatus))
      , level :: !(WipLabel)
      }

renderApproval :: Span.RenderedStrings -> WipApproval -> Domain.Approval
renderApproval strings (WipApproval field_status field_level) =
  Domain.Approval (field_status) (renderLabel strings field_level)

type WipApprovalAssignment = Domain.ApprovalAssignment
renderApprovalAssignment :: Span.RenderedStrings -> WipApprovalAssignment -> Domain.ApprovalAssignment
renderApprovalAssignment _ value = value

type WipApprovalDateTime = Domain.ApprovalDateTime
renderApprovalDateTime :: Span.RenderedStrings -> WipApprovalDateTime -> Domain.ApprovalDateTime
renderApprovalDateTime _ value = value

type WipApprovalPersonOrganization = Domain.ApprovalPersonOrganization
renderApprovalPersonOrganization :: Span.RenderedStrings -> WipApprovalPersonOrganization -> Domain.ApprovalPersonOrganization
renderApprovalPersonOrganization _ value = value

data WipApprovalRelationship
  = WipApprovalRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingApproval :: !(M.Ref (Domain.Approval))
      , relatedApproval :: !(M.Ref (Domain.Approval))
      }

renderApprovalRelationship :: Span.RenderedStrings -> WipApprovalRelationship -> Domain.ApprovalRelationship
renderApprovalRelationship strings (WipApprovalRelationship field_name field_description field_relatingApproval field_relatedApproval) =
  Domain.ApprovalRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingApproval) (field_relatedApproval)

data WipApprovalRole
  = WipApprovalRole
      { role_ :: !(WipLabel)
      }

renderApprovalRole :: Span.RenderedStrings -> WipApprovalRole -> Domain.ApprovalRole
renderApprovalRole strings (WipApprovalRole field_role_) =
  Domain.ApprovalRole (renderLabel strings field_role_)

data WipApprovalStatus
  = WipApprovalStatus
      { name :: !(WipLabel)
      }

renderApprovalStatus :: Span.RenderedStrings -> WipApprovalStatus -> Domain.ApprovalStatus
renderApprovalStatus strings (WipApprovalStatus field_name) =
  Domain.ApprovalStatus (renderLabel strings field_name)

type WipApproximationTolerance = Domain.ApproximationTolerance
renderApproximationTolerance :: Span.RenderedStrings -> WipApproximationTolerance -> Domain.ApproximationTolerance
renderApproximationTolerance _ value = value

type WipApproximationToleranceDeviation = Domain.ApproximationToleranceDeviation
renderApproximationToleranceDeviation :: Span.RenderedStrings -> WipApproximationToleranceDeviation -> Domain.ApproximationToleranceDeviation
renderApproximationToleranceDeviation _ value = value

type WipApproximationToleranceParameter = Domain.ApproximationToleranceParameter
renderApproximationToleranceParameter :: Span.RenderedStrings -> WipApproximationToleranceParameter -> Domain.ApproximationToleranceParameter
renderApproximationToleranceParameter _ value = value

type WipAreaInSet = Domain.AreaInSet
renderAreaInSet :: Span.RenderedStrings -> WipAreaInSet -> Domain.AreaInSet
renderAreaInSet _ value = value

data WipAreaMeasureWithUnit
  = WipAreaMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderAreaMeasureWithUnit :: Span.RenderedStrings -> WipAreaMeasureWithUnit -> Domain.AreaMeasureWithUnit
renderAreaMeasureWithUnit strings (WipAreaMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.AreaMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipAreaUnit = Domain.AreaUnit
renderAreaUnit :: Span.RenderedStrings -> WipAreaUnit -> Domain.AreaUnit
renderAreaUnit _ value = value

type WipAsinFunction = Domain.AsinFunction
renderAsinFunction :: Span.RenderedStrings -> WipAsinFunction -> Domain.AsinFunction
renderAsinFunction _ value = value

data WipAssemblyComponentUsage
  = WipAssemblyComponentUsage
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , referenceDesignator :: !(P.Maybe (WipIdentifier))
      }

renderAssemblyComponentUsage :: Span.RenderedStrings -> WipAssemblyComponentUsage -> Domain.AssemblyComponentUsage
renderAssemblyComponentUsage strings (WipAssemblyComponentUsage field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_referenceDesignator) =
  Domain.AssemblyComponentUsage (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipAssemblyComponentUsageSubstitute
  = WipAssemblyComponentUsageSubstitute
      { name :: !(WipLabel)
      , definition :: !(P.Maybe (WipText))
      , base :: !(M.Ref (Domain.AssemblyComponentUsage))
      , substitute :: !(M.Ref (Domain.AssemblyComponentUsage))
      }

renderAssemblyComponentUsageSubstitute :: Span.RenderedStrings -> WipAssemblyComponentUsageSubstitute -> Domain.AssemblyComponentUsageSubstitute
renderAssemblyComponentUsageSubstitute strings (WipAssemblyComponentUsageSubstitute field_name field_definition field_base field_substitute) =
  Domain.AssemblyComponentUsageSubstitute (renderLabel strings field_name) (case field_definition of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_base) (field_substitute)

type WipAtanFunction = Domain.AtanFunction
renderAtanFunction :: Span.RenderedStrings -> WipAtanFunction -> Domain.AtanFunction
renderAtanFunction _ value = value

data WipAttributeClassificationAssignment
  = WipAttributeClassificationAssignment
      { assignedClass :: !(M.Ref (Domain.Group))
      , attributeName :: !(WipLabel)
      , role_ :: !(M.Ref (Domain.ClassificationRole))
      }

renderAttributeClassificationAssignment :: Span.RenderedStrings -> WipAttributeClassificationAssignment -> Domain.AttributeClassificationAssignment
renderAttributeClassificationAssignment strings (WipAttributeClassificationAssignment field_assignedClass field_attributeName field_role_) =
  Domain.AttributeClassificationAssignment (field_assignedClass) (renderLabel strings field_attributeName) (field_role_)

data WipAttributeLanguageAssignment
  = WipAttributeLanguageAssignment
      { assignedClass :: !(M.Ref (Domain.Group))
      , attributeName :: !(WipLabel)
      , role_ :: !(M.Ref (Domain.ClassificationRole))
      , items :: !(S.SmallArray (Domain.AttributeLanguageItem))
      }

renderAttributeLanguageAssignment :: Span.RenderedStrings -> WipAttributeLanguageAssignment -> Domain.AttributeLanguageAssignment
renderAttributeLanguageAssignment strings (WipAttributeLanguageAssignment field_assignedClass field_attributeName field_role_ field_items) =
  Domain.AttributeLanguageAssignment (field_assignedClass) (renderLabel strings field_attributeName) (field_role_) (field_items)

data WipAttributeValueAssignment
  = WipAttributeValueAssignment
      { attributeName :: !(WipLabel)
      , attributeValue :: !(WipAttributeType)
      , role_ :: !(M.Ref (Domain.AttributeValueRole))
      }

renderAttributeValueAssignment :: Span.RenderedStrings -> WipAttributeValueAssignment -> Domain.AttributeValueAssignment
renderAttributeValueAssignment strings (WipAttributeValueAssignment field_attributeName field_attributeValue field_role_) =
  Domain.AttributeValueAssignment (renderLabel strings field_attributeName) (renderAttributeType strings field_attributeValue) (field_role_)

data WipAttributeValueRole
  = WipAttributeValueRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderAttributeValueRole :: Span.RenderedStrings -> WipAttributeValueRole -> Domain.AttributeValueRole
renderAttributeValueRole strings (WipAttributeValueRole field_name field_description) =
  Domain.AttributeValueRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipAxis1Placement
  = WipAxis1Placement
      { name :: !(WipLabel)
      , location :: !(M.Ref (Domain.CartesianPoint))
      , axis :: !(P.Maybe (M.Ref (Domain.Direction)))
      }

renderAxis1Placement :: Span.RenderedStrings -> WipAxis1Placement -> Domain.Axis1Placement
renderAxis1Placement strings (WipAxis1Placement field_name field_location field_axis) =
  Domain.Axis1Placement (renderLabel strings field_name) (field_location) (field_axis)

data WipAxis2Placement2D
  = WipAxis2Placement2D
      { name :: !(WipLabel)
      , location :: !(M.Ref (Domain.CartesianPoint))
      , refDirection :: !(P.Maybe (M.Ref (Domain.Direction)))
      }

renderAxis2Placement2D :: Span.RenderedStrings -> WipAxis2Placement2D -> Domain.Axis2Placement2D
renderAxis2Placement2D strings (WipAxis2Placement2D field_name field_location field_refDirection) =
  Domain.Axis2Placement2D (renderLabel strings field_name) (field_location) (field_refDirection)

data WipAxis2Placement3D
  = WipAxis2Placement3D
      { name :: !(WipLabel)
      , location :: !(M.Ref (Domain.CartesianPoint))
      , axis :: !(P.Maybe (M.Ref (Domain.Direction)))
      , refDirection :: !(P.Maybe (M.Ref (Domain.Direction)))
      }

renderAxis2Placement3D :: Span.RenderedStrings -> WipAxis2Placement3D -> Domain.Axis2Placement3D
renderAxis2Placement3D strings (WipAxis2Placement3D field_name field_location field_axis field_refDirection) =
  Domain.Axis2Placement3D (renderLabel strings field_name) (field_location) (field_axis) (field_refDirection)

data WipBSplineCurve
  = WipBSplineCurve
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderBSplineCurve :: Span.RenderedStrings -> WipBSplineCurve -> Domain.BSplineCurve
renderBSplineCurve strings (WipBSplineCurve field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect) =
  Domain.BSplineCurve (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect)

data WipBSplineCurveWithKnots
  = WipBSplineCurveWithKnots
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      , knotMultiplicities :: !(A.PrimArray (I.Int64))
      , knots :: !(A.PrimArray (Domain.ParameterValue))
      , knotSpec :: !(Domain.KnotType)
      }

renderBSplineCurveWithKnots :: Span.RenderedStrings -> WipBSplineCurveWithKnots -> Domain.BSplineCurveWithKnots
renderBSplineCurveWithKnots strings (WipBSplineCurveWithKnots field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect field_knotMultiplicities field_knots field_knotSpec) =
  Domain.BSplineCurveWithKnots (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect) (field_knotMultiplicities) (field_knots) (field_knotSpec)

data WipBSplineSurface
  = WipBSplineSurface
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderBSplineSurface :: Span.RenderedStrings -> WipBSplineSurface -> Domain.BSplineSurface
renderBSplineSurface strings (WipBSplineSurface field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect) =
  Domain.BSplineSurface (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect)

data WipBSplineSurfaceWithKnots
  = WipBSplineSurfaceWithKnots
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      , uMultiplicities :: !(A.PrimArray (I.Int64))
      , vMultiplicities :: !(A.PrimArray (I.Int64))
      , uKnots :: !(A.PrimArray (Domain.ParameterValue))
      , vKnots :: !(A.PrimArray (Domain.ParameterValue))
      , knotSpec :: !(Domain.KnotType)
      }

renderBSplineSurfaceWithKnots :: Span.RenderedStrings -> WipBSplineSurfaceWithKnots -> Domain.BSplineSurfaceWithKnots
renderBSplineSurfaceWithKnots strings (WipBSplineSurfaceWithKnots field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect field_uMultiplicities field_vMultiplicities field_uKnots field_vKnots field_knotSpec) =
  Domain.BSplineSurfaceWithKnots (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect) (field_uMultiplicities) (field_vMultiplicities) (field_uKnots) (field_vKnots) (field_knotSpec)

type WipBackgroundColour = Domain.BackgroundColour
renderBackgroundColour :: Span.RenderedStrings -> WipBackgroundColour -> Domain.BackgroundColour
renderBackgroundColour _ value = value

data WipBarringHole
  = WipBarringHole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderBarringHole :: Span.RenderedStrings -> WipBarringHole -> Domain.BarringHole
renderBarringHole strings (WipBarringHole field_name field_description) =
  Domain.BarringHole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipBead
  = WipBead
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderBead :: Span.RenderedStrings -> WipBead -> Domain.Bead
renderBead strings (WipBead field_name field_description) =
  Domain.Bead (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipBeadEnd
  = WipBeadEnd
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderBeadEnd :: Span.RenderedStrings -> WipBeadEnd -> Domain.BeadEnd
renderBeadEnd strings (WipBeadEnd field_name field_description field_ofShape field_productDefinitional) =
  Domain.BeadEnd (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipBezierCurve
  = WipBezierCurve
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderBezierCurve :: Span.RenderedStrings -> WipBezierCurve -> Domain.BezierCurve
renderBezierCurve strings (WipBezierCurve field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect) =
  Domain.BezierCurve (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect)

data WipBezierSurface
  = WipBezierSurface
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderBezierSurface :: Span.RenderedStrings -> WipBezierSurface -> Domain.BezierSurface
renderBezierSurface strings (WipBezierSurface field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect) =
  Domain.BezierSurface (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect)

type WipBinaryBooleanExpression = Domain.BinaryBooleanExpression
renderBinaryBooleanExpression :: Span.RenderedStrings -> WipBinaryBooleanExpression -> Domain.BinaryBooleanExpression
renderBinaryBooleanExpression _ value = value

type WipBinaryFunctionCall = Domain.BinaryFunctionCall
renderBinaryFunctionCall :: Span.RenderedStrings -> WipBinaryFunctionCall -> Domain.BinaryFunctionCall
renderBinaryFunctionCall _ value = value

type WipBinaryGenericExpression = Domain.BinaryGenericExpression
renderBinaryGenericExpression :: Span.RenderedStrings -> WipBinaryGenericExpression -> Domain.BinaryGenericExpression
renderBinaryGenericExpression _ value = value

type WipBinaryNumericExpression = Domain.BinaryNumericExpression
renderBinaryNumericExpression :: Span.RenderedStrings -> WipBinaryNumericExpression -> Domain.BinaryNumericExpression
renderBinaryNumericExpression _ value = value

data WipBlock
  = WipBlock
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , x :: !(Domain.PositiveLengthMeasure)
      , y :: !(Domain.PositiveLengthMeasure)
      , z :: !(Domain.PositiveLengthMeasure)
      }

renderBlock :: Span.RenderedStrings -> WipBlock -> Domain.Block
renderBlock strings (WipBlock field_name field_position field_x field_y field_z) =
  Domain.Block (renderLabel strings field_name) (field_position) (field_x) (field_y) (field_z)

type WipBooleanDefinedFunction = Domain.BooleanDefinedFunction
renderBooleanDefinedFunction :: Span.RenderedStrings -> WipBooleanDefinedFunction -> Domain.BooleanDefinedFunction
renderBooleanDefinedFunction _ value = value

type WipBooleanExpression = Domain.BooleanExpression
renderBooleanExpression :: Span.RenderedStrings -> WipBooleanExpression -> Domain.BooleanExpression
renderBooleanExpression _ value = value

type WipBooleanLiteral = Domain.BooleanLiteral
renderBooleanLiteral :: Span.RenderedStrings -> WipBooleanLiteral -> Domain.BooleanLiteral
renderBooleanLiteral _ value = value

data WipBooleanResult
  = WipBooleanResult
      { name :: !(WipLabel)
      , operator :: !(Domain.BooleanOperator)
      , firstOperand :: !(Domain.BooleanOperand)
      , secondOperand :: !(Domain.BooleanOperand)
      }

renderBooleanResult :: Span.RenderedStrings -> WipBooleanResult -> Domain.BooleanResult
renderBooleanResult strings (WipBooleanResult field_name field_operator field_firstOperand field_secondOperand) =
  Domain.BooleanResult (renderLabel strings field_name) (field_operator) (field_firstOperand) (field_secondOperand)

type WipBooleanVariable = Domain.BooleanVariable
renderBooleanVariable :: Span.RenderedStrings -> WipBooleanVariable -> Domain.BooleanVariable
renderBooleanVariable _ value = value

data WipBoss
  = WipBoss
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderBoss :: Span.RenderedStrings -> WipBoss -> Domain.Boss
renderBoss strings (WipBoss field_name field_description) =
  Domain.Boss (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipBossTop
  = WipBossTop
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderBossTop :: Span.RenderedStrings -> WipBossTop -> Domain.BossTop
renderBossTop strings (WipBossTop field_name field_description field_ofShape field_productDefinitional) =
  Domain.BossTop (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipBoundaryCurve
  = WipBoundaryCurve
      { name :: !(WipLabel)
      , segments :: !(A.PrimArray (M.Ref (Domain.CompositeCurveSegment)))
      , selfIntersect :: !(M.Logical)
      }

renderBoundaryCurve :: Span.RenderedStrings -> WipBoundaryCurve -> Domain.BoundaryCurve
renderBoundaryCurve strings (WipBoundaryCurve field_name field_segments field_selfIntersect) =
  Domain.BoundaryCurve (renderLabel strings field_name) (field_segments) (field_selfIntersect)

data WipBoundedCurve
  = WipBoundedCurve
      { name :: !(WipLabel)
      }

renderBoundedCurve :: Span.RenderedStrings -> WipBoundedCurve -> Domain.BoundedCurve
renderBoundedCurve strings (WipBoundedCurve field_name) =
  Domain.BoundedCurve (renderLabel strings field_name)

data WipBoundedPcurve
  = WipBoundedPcurve
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , referenceToCurve :: !(M.Ref (Domain.DefinitionalRepresentation))
      }

renderBoundedPcurve :: Span.RenderedStrings -> WipBoundedPcurve -> Domain.BoundedPcurve
renderBoundedPcurve strings (WipBoundedPcurve field_name field_basisSurface field_referenceToCurve) =
  Domain.BoundedPcurve (renderLabel strings field_name) (field_basisSurface) (field_referenceToCurve)

data WipBoundedSurface
  = WipBoundedSurface
      { name :: !(WipLabel)
      }

renderBoundedSurface :: Span.RenderedStrings -> WipBoundedSurface -> Domain.BoundedSurface
renderBoundedSurface strings (WipBoundedSurface field_name) =
  Domain.BoundedSurface (renderLabel strings field_name)

data WipBoundedSurfaceCurve
  = WipBoundedSurfaceCurve
      { name :: !(WipLabel)
      , curve3D :: !(M.Ref (Domain.Curve))
      , associatedGeometry :: !(S.SmallArray (Domain.PcurveOrSurface))
      , masterRepresentation :: !(Domain.PreferredSurfaceCurveRepresentation)
      }

renderBoundedSurfaceCurve :: Span.RenderedStrings -> WipBoundedSurfaceCurve -> Domain.BoundedSurfaceCurve
renderBoundedSurfaceCurve strings (WipBoundedSurfaceCurve field_name field_curve3D field_associatedGeometry field_masterRepresentation) =
  Domain.BoundedSurfaceCurve (renderLabel strings field_name) (field_curve3D) (field_associatedGeometry) (field_masterRepresentation)

type WipBoxDomain = Domain.BoxDomain
renderBoxDomain :: Span.RenderedStrings -> WipBoxDomain -> Domain.BoxDomain
renderBoxDomain _ value = value

data WipBoxedHalfSpace
  = WipBoxedHalfSpace
      { name :: !(WipLabel)
      , baseSurface :: !(M.Ref (Domain.Surface))
      , agreementFlag :: !(P.Bool)
      , enclosure :: !(M.Ref (Domain.BoxDomain))
      }

renderBoxedHalfSpace :: Span.RenderedStrings -> WipBoxedHalfSpace -> Domain.BoxedHalfSpace
renderBoxedHalfSpace strings (WipBoxedHalfSpace field_name field_baseSurface field_agreementFlag field_enclosure) =
  Domain.BoxedHalfSpace (renderLabel strings field_name) (field_baseSurface) (field_agreementFlag) (field_enclosure)

data WipBrepWithVoids
  = WipBrepWithVoids
      { name :: !(WipLabel)
      , outer :: !(M.Ref (Domain.ClosedShell))
      , voids :: !(A.PrimArray (M.Ref (Domain.OrientedClosedShell)))
      }

renderBrepWithVoids :: Span.RenderedStrings -> WipBrepWithVoids -> Domain.BrepWithVoids
renderBrepWithVoids strings (WipBrepWithVoids field_name field_outer field_voids) =
  Domain.BrepWithVoids (renderLabel strings field_name) (field_outer) (field_voids)

type WipCalendarDate = Domain.CalendarDate
renderCalendarDate :: Span.RenderedStrings -> WipCalendarDate -> Domain.CalendarDate
renderCalendarDate _ value = value

data WipCameraImage
  = WipCameraImage
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.CameraUsage))
      , mappingTarget :: !(M.Ref (Domain.PlanarBox))
      }

renderCameraImage :: Span.RenderedStrings -> WipCameraImage -> Domain.CameraImage
renderCameraImage strings (WipCameraImage field_name field_mappingSource field_mappingTarget) =
  Domain.CameraImage (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipCameraImage2DWithScale
  = WipCameraImage2DWithScale
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.CameraUsage))
      , mappingTarget :: !(M.Ref (Domain.PlanarBox))
      }

renderCameraImage2DWithScale :: Span.RenderedStrings -> WipCameraImage2DWithScale -> Domain.CameraImage2DWithScale
renderCameraImage2DWithScale strings (WipCameraImage2DWithScale field_name field_mappingSource field_mappingTarget) =
  Domain.CameraImage2DWithScale (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipCameraImage3DWithScale
  = WipCameraImage3DWithScale
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.CameraUsage))
      , mappingTarget :: !(M.Ref (Domain.PlanarBox))
      }

renderCameraImage3DWithScale :: Span.RenderedStrings -> WipCameraImage3DWithScale -> Domain.CameraImage3DWithScale
renderCameraImage3DWithScale strings (WipCameraImage3DWithScale field_name field_mappingSource field_mappingTarget) =
  Domain.CameraImage3DWithScale (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipCameraModel
  = WipCameraModel
      { name :: !(WipLabel)
      }

renderCameraModel :: Span.RenderedStrings -> WipCameraModel -> Domain.CameraModel
renderCameraModel strings (WipCameraModel field_name) =
  Domain.CameraModel (renderLabel strings field_name)

data WipCameraModelD2
  = WipCameraModelD2
      { name :: !(WipLabel)
      , viewWindow :: !(M.Ref (Domain.PlanarBox))
      , viewWindowClipping :: !(P.Bool)
      }

renderCameraModelD2 :: Span.RenderedStrings -> WipCameraModelD2 -> Domain.CameraModelD2
renderCameraModelD2 strings (WipCameraModelD2 field_name field_viewWindow field_viewWindowClipping) =
  Domain.CameraModelD2 (renderLabel strings field_name) (field_viewWindow) (field_viewWindowClipping)

data WipCameraModelD3
  = WipCameraModelD3
      { name :: !(WipLabel)
      , viewReferenceSystem :: !(M.Ref (Domain.Axis2Placement3D))
      , perspectiveOfVolume :: !(M.Ref (Domain.ViewVolume))
      }

renderCameraModelD3 :: Span.RenderedStrings -> WipCameraModelD3 -> Domain.CameraModelD3
renderCameraModelD3 strings (WipCameraModelD3 field_name field_viewReferenceSystem field_perspectiveOfVolume) =
  Domain.CameraModelD3 (renderLabel strings field_name) (field_viewReferenceSystem) (field_perspectiveOfVolume)

data WipCameraModelD3WithHlhsr
  = WipCameraModelD3WithHlhsr
      { name :: !(WipLabel)
      , viewReferenceSystem :: !(M.Ref (Domain.Axis2Placement3D))
      , perspectiveOfVolume :: !(M.Ref (Domain.ViewVolume))
      , hiddenLineSurfaceRemoval :: !(P.Bool)
      }

renderCameraModelD3WithHlhsr :: Span.RenderedStrings -> WipCameraModelD3WithHlhsr -> Domain.CameraModelD3WithHlhsr
renderCameraModelD3WithHlhsr strings (WipCameraModelD3WithHlhsr field_name field_viewReferenceSystem field_perspectiveOfVolume field_hiddenLineSurfaceRemoval) =
  Domain.CameraModelD3WithHlhsr (renderLabel strings field_name) (field_viewReferenceSystem) (field_perspectiveOfVolume) (field_hiddenLineSurfaceRemoval)

type WipCameraUsage = Domain.CameraUsage
renderCameraUsage :: Span.RenderedStrings -> WipCameraUsage -> Domain.CameraUsage
renderCameraUsage _ value = value

data WipCartesianPoint
  = WipCartesianPoint
      { name :: !(WipLabel)
      , coordinates :: !(A.PrimArray (Domain.LengthMeasure))
      }

renderCartesianPoint :: Span.RenderedStrings -> WipCartesianPoint -> Domain.CartesianPoint
renderCartesianPoint strings (WipCartesianPoint field_name field_coordinates) =
  Domain.CartesianPoint (renderLabel strings field_name) (field_coordinates)

data WipCartesianTransformationOperator
  = WipCartesianTransformationOperator
      { representationItemName :: !(WipLabel)
      , functionallyDefinedTransformationName :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , axis1 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , axis2 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , localOrigin :: !(M.Ref (Domain.CartesianPoint))
      , scale :: !(P.Maybe (P.Double))
      }

renderCartesianTransformationOperator :: Span.RenderedStrings -> WipCartesianTransformationOperator -> Domain.CartesianTransformationOperator
renderCartesianTransformationOperator strings (WipCartesianTransformationOperator field_representationItemName field_functionallyDefinedTransformationName field_description field_axis1 field_axis2 field_localOrigin field_scale) =
  Domain.CartesianTransformationOperator (renderLabel strings field_representationItemName) (renderLabel strings field_functionallyDefinedTransformationName) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_axis1) (field_axis2) (field_localOrigin) (field_scale)

data WipCartesianTransformationOperator2D
  = WipCartesianTransformationOperator2D
      { representationItemName :: !(WipLabel)
      , functionallyDefinedTransformationName :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , axis1 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , axis2 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , localOrigin :: !(M.Ref (Domain.CartesianPoint))
      , scale :: !(P.Maybe (P.Double))
      }

renderCartesianTransformationOperator2D :: Span.RenderedStrings -> WipCartesianTransformationOperator2D -> Domain.CartesianTransformationOperator2D
renderCartesianTransformationOperator2D strings (WipCartesianTransformationOperator2D field_representationItemName field_functionallyDefinedTransformationName field_description field_axis1 field_axis2 field_localOrigin field_scale) =
  Domain.CartesianTransformationOperator2D (renderLabel strings field_representationItemName) (renderLabel strings field_functionallyDefinedTransformationName) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_axis1) (field_axis2) (field_localOrigin) (field_scale)

data WipCartesianTransformationOperator3D
  = WipCartesianTransformationOperator3D
      { representationItemName :: !(WipLabel)
      , functionallyDefinedTransformationName :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , axis1 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , axis2 :: !(P.Maybe (M.Ref (Domain.Direction)))
      , localOrigin :: !(M.Ref (Domain.CartesianPoint))
      , scale :: !(P.Maybe (P.Double))
      , axis3 :: !(P.Maybe (M.Ref (Domain.Direction)))
      }

renderCartesianTransformationOperator3D :: Span.RenderedStrings -> WipCartesianTransformationOperator3D -> Domain.CartesianTransformationOperator3D
renderCartesianTransformationOperator3D strings (WipCartesianTransformationOperator3D field_representationItemName field_functionallyDefinedTransformationName field_description field_axis1 field_axis2 field_localOrigin field_scale field_axis3) =
  Domain.CartesianTransformationOperator3D (renderLabel strings field_representationItemName) (renderLabel strings field_functionallyDefinedTransformationName) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_axis1) (field_axis2) (field_localOrigin) (field_scale) (field_axis3)

data WipCelsiusTemperatureMeasureWithUnit
  = WipCelsiusTemperatureMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderCelsiusTemperatureMeasureWithUnit :: Span.RenderedStrings -> WipCelsiusTemperatureMeasureWithUnit -> Domain.CelsiusTemperatureMeasureWithUnit
renderCelsiusTemperatureMeasureWithUnit strings (WipCelsiusTemperatureMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.CelsiusTemperatureMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

data WipCentreOfSymmetry
  = WipCentreOfSymmetry
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderCentreOfSymmetry :: Span.RenderedStrings -> WipCentreOfSymmetry -> Domain.CentreOfSymmetry
renderCentreOfSymmetry strings (WipCentreOfSymmetry field_name field_description field_ofShape field_productDefinitional) =
  Domain.CentreOfSymmetry (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipCertification
  = WipCertification
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , kind :: !(M.Ref (Domain.CertificationType))
      }

renderCertification :: Span.RenderedStrings -> WipCertification -> Domain.Certification
renderCertification strings (WipCertification field_name field_purpose field_kind) =
  Domain.Certification (renderLabel strings field_name) (renderText strings field_purpose) (field_kind)

type WipCertificationAssignment = Domain.CertificationAssignment
renderCertificationAssignment :: Span.RenderedStrings -> WipCertificationAssignment -> Domain.CertificationAssignment
renderCertificationAssignment _ value = value

data WipCertificationType
  = WipCertificationType
      { description :: !(WipLabel)
      }

renderCertificationType :: Span.RenderedStrings -> WipCertificationType -> Domain.CertificationType
renderCertificationType strings (WipCertificationType field_description) =
  Domain.CertificationType (renderLabel strings field_description)

data WipChamfer
  = WipChamfer
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderChamfer :: Span.RenderedStrings -> WipChamfer -> Domain.Chamfer
renderChamfer strings (WipChamfer field_name field_description field_ofShape field_productDefinitional) =
  Domain.Chamfer (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipChamferOffset
  = WipChamferOffset
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderChamferOffset :: Span.RenderedStrings -> WipChamferOffset -> Domain.ChamferOffset
renderChamferOffset strings (WipChamferOffset field_name field_description field_ofShape field_productDefinitional) =
  Domain.ChamferOffset (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipCharacterGlyphSymbol
  = WipCharacterGlyphSymbol
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      , characterBox :: !(M.Ref (Domain.PlanarExtent))
      , baselineRatio :: !(Domain.RatioMeasure)
      }

renderCharacterGlyphSymbol :: Span.RenderedStrings -> WipCharacterGlyphSymbol -> Domain.CharacterGlyphSymbol
renderCharacterGlyphSymbol strings (WipCharacterGlyphSymbol field_name field_items field_contextOfItems field_characterBox field_baselineRatio) =
  Domain.CharacterGlyphSymbol (renderLabel strings field_name) (field_items) (field_contextOfItems) (field_characterBox) (field_baselineRatio)

data WipCharacterizedClass
  = WipCharacterizedClass
      { characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      , groupName :: !(WipLabel)
      , groupDescription :: !(P.Maybe (WipText))
      }

renderCharacterizedClass :: Span.RenderedStrings -> WipCharacterizedClass -> Domain.CharacterizedClass
renderCharacterizedClass strings (WipCharacterizedClass field_characterizedObjectName field_characterizedObjectDescription field_groupName field_groupDescription) =
  Domain.CharacterizedClass (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderLabel strings field_groupName) (case field_groupDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipCharacterizedObject
  = WipCharacterizedObject
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderCharacterizedObject :: Span.RenderedStrings -> WipCharacterizedObject -> Domain.CharacterizedObject
renderCharacterizedObject strings (WipCharacterizedObject field_name field_description) =
  Domain.CharacterizedObject (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipCircle
  = WipCircle
      { name :: !(WipLabel)
      , position :: !(Domain.Axis2Placement)
      , radius :: !(Domain.PositiveLengthMeasure)
      }

renderCircle :: Span.RenderedStrings -> WipCircle -> Domain.Circle
renderCircle strings (WipCircle field_name field_position field_radius) =
  Domain.Circle (renderLabel strings field_name) (field_position) (field_radius)

data WipCircularClosedProfile
  = WipCircularClosedProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderCircularClosedProfile :: Span.RenderedStrings -> WipCircularClosedProfile -> Domain.CircularClosedProfile
renderCircularClosedProfile strings (WipCircularClosedProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.CircularClosedProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipCircularPattern
  = WipCircularPattern
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderCircularPattern :: Span.RenderedStrings -> WipCircularPattern -> Domain.CircularPattern
renderCircularPattern strings (WipCircularPattern field_name field_description) =
  Domain.CircularPattern (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipCircularRunoutTolerance
  = WipCircularRunoutTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderCircularRunoutTolerance :: Span.RenderedStrings -> WipCircularRunoutTolerance -> Domain.CircularRunoutTolerance
renderCircularRunoutTolerance strings (WipCircularRunoutTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.CircularRunoutTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipClass
  = WipClass
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderClass :: Span.RenderedStrings -> WipClass -> Domain.Class
renderClass strings (WipClass field_name field_description) =
  Domain.Class (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipClassSystem
  = WipClassSystem
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderClassSystem :: Span.RenderedStrings -> WipClassSystem -> Domain.ClassSystem
renderClassSystem strings (WipClassSystem field_name field_description) =
  Domain.ClassSystem (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipClassUsageEffectivityContextAssignment = Domain.ClassUsageEffectivityContextAssignment
renderClassUsageEffectivityContextAssignment :: Span.RenderedStrings -> WipClassUsageEffectivityContextAssignment -> Domain.ClassUsageEffectivityContextAssignment
renderClassUsageEffectivityContextAssignment _ value = value

type WipClassificationAssignment = Domain.ClassificationAssignment
renderClassificationAssignment :: Span.RenderedStrings -> WipClassificationAssignment -> Domain.ClassificationAssignment
renderClassificationAssignment _ value = value

data WipClassificationRole
  = WipClassificationRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderClassificationRole :: Span.RenderedStrings -> WipClassificationRole -> Domain.ClassificationRole
renderClassificationRole strings (WipClassificationRole field_name field_description) =
  Domain.ClassificationRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipClosedPathProfile
  = WipClosedPathProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderClosedPathProfile :: Span.RenderedStrings -> WipClosedPathProfile -> Domain.ClosedPathProfile
renderClosedPathProfile strings (WipClosedPathProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.ClosedPathProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipClosedShell
  = WipClosedShell
      { name :: !(WipLabel)
      , cfsFaces :: !(A.PrimArray (M.Ref (Domain.Face)))
      }

renderClosedShell :: Span.RenderedStrings -> WipClosedShell -> Domain.ClosedShell
renderClosedShell strings (WipClosedShell field_name field_cfsFaces) =
  Domain.ClosedShell (renderLabel strings field_name) (field_cfsFaces)

data WipCoaxialityTolerance
  = WipCoaxialityTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderCoaxialityTolerance :: Span.RenderedStrings -> WipCoaxialityTolerance -> Domain.CoaxialityTolerance
renderCoaxialityTolerance strings (WipCoaxialityTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.CoaxialityTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

type WipColour = Domain.Colour
renderColour :: Span.RenderedStrings -> WipColour -> Domain.Colour
renderColour _ value = value

data WipColourRgb
  = WipColourRgb
      { name :: !(WipLabel)
      , red :: !(P.Double)
      , green :: !(P.Double)
      , blue :: !(P.Double)
      }

renderColourRgb :: Span.RenderedStrings -> WipColourRgb -> Domain.ColourRgb
renderColourRgb strings (WipColourRgb field_name field_red field_green field_blue) =
  Domain.ColourRgb (renderLabel strings field_name) (field_red) (field_green) (field_blue)

data WipColourSpecification
  = WipColourSpecification
      { name :: !(WipLabel)
      }

renderColourSpecification :: Span.RenderedStrings -> WipColourSpecification -> Domain.ColourSpecification
renderColourSpecification strings (WipColourSpecification field_name) =
  Domain.ColourSpecification (renderLabel strings field_name)

data WipCommonDatum
  = WipCommonDatum
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , identification :: !(WipIdentifier)
      }

renderCommonDatum :: Span.RenderedStrings -> WipCommonDatum -> Domain.CommonDatum
renderCommonDatum strings (WipCommonDatum field_name field_description field_ofShape field_productDefinitional field_identification) =
  Domain.CommonDatum (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (renderIdentifier strings field_identification)

type WipComparisonEqual = Domain.ComparisonEqual
renderComparisonEqual :: Span.RenderedStrings -> WipComparisonEqual -> Domain.ComparisonEqual
renderComparisonEqual _ value = value

type WipComparisonExpression = Domain.ComparisonExpression
renderComparisonExpression :: Span.RenderedStrings -> WipComparisonExpression -> Domain.ComparisonExpression
renderComparisonExpression _ value = value

type WipComparisonGreater = Domain.ComparisonGreater
renderComparisonGreater :: Span.RenderedStrings -> WipComparisonGreater -> Domain.ComparisonGreater
renderComparisonGreater _ value = value

type WipComparisonGreaterEqual = Domain.ComparisonGreaterEqual
renderComparisonGreaterEqual :: Span.RenderedStrings -> WipComparisonGreaterEqual -> Domain.ComparisonGreaterEqual
renderComparisonGreaterEqual _ value = value

type WipComparisonLess = Domain.ComparisonLess
renderComparisonLess :: Span.RenderedStrings -> WipComparisonLess -> Domain.ComparisonLess
renderComparisonLess _ value = value

type WipComparisonLessEqual = Domain.ComparisonLessEqual
renderComparisonLessEqual :: Span.RenderedStrings -> WipComparisonLessEqual -> Domain.ComparisonLessEqual
renderComparisonLessEqual _ value = value

type WipComparisonNotEqual = Domain.ComparisonNotEqual
renderComparisonNotEqual :: Span.RenderedStrings -> WipComparisonNotEqual -> Domain.ComparisonNotEqual
renderComparisonNotEqual _ value = value

data WipCompositeCurve
  = WipCompositeCurve
      { name :: !(WipLabel)
      , segments :: !(A.PrimArray (M.Ref (Domain.CompositeCurveSegment)))
      , selfIntersect :: !(M.Logical)
      }

renderCompositeCurve :: Span.RenderedStrings -> WipCompositeCurve -> Domain.CompositeCurve
renderCompositeCurve strings (WipCompositeCurve field_name field_segments field_selfIntersect) =
  Domain.CompositeCurve (renderLabel strings field_name) (field_segments) (field_selfIntersect)

data WipCompositeCurveOnSurface
  = WipCompositeCurveOnSurface
      { name :: !(WipLabel)
      , segments :: !(A.PrimArray (M.Ref (Domain.CompositeCurveSegment)))
      , selfIntersect :: !(M.Logical)
      }

renderCompositeCurveOnSurface :: Span.RenderedStrings -> WipCompositeCurveOnSurface -> Domain.CompositeCurveOnSurface
renderCompositeCurveOnSurface strings (WipCompositeCurveOnSurface field_name field_segments field_selfIntersect) =
  Domain.CompositeCurveOnSurface (renderLabel strings field_name) (field_segments) (field_selfIntersect)

type WipCompositeCurveSegment = Domain.CompositeCurveSegment
renderCompositeCurveSegment :: Span.RenderedStrings -> WipCompositeCurveSegment -> Domain.CompositeCurveSegment
renderCompositeCurveSegment _ value = value

data WipCompositeHole
  = WipCompositeHole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderCompositeHole :: Span.RenderedStrings -> WipCompositeHole -> Domain.CompositeHole
renderCompositeHole strings (WipCompositeHole field_name field_description) =
  Domain.CompositeHole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipCompositeShapeAspect
  = WipCompositeShapeAspect
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderCompositeShapeAspect :: Span.RenderedStrings -> WipCompositeShapeAspect -> Domain.CompositeShapeAspect
renderCompositeShapeAspect strings (WipCompositeShapeAspect field_name field_description field_ofShape field_productDefinitional) =
  Domain.CompositeShapeAspect (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipCompositeText
  = WipCompositeText
      { name :: !(WipLabel)
      , collectedText :: !(S.SmallArray (Domain.TextOrCharacter))
      }

renderCompositeText :: Span.RenderedStrings -> WipCompositeText -> Domain.CompositeText
renderCompositeText strings (WipCompositeText field_name field_collectedText) =
  Domain.CompositeText (renderLabel strings field_name) (field_collectedText)

data WipCompositeTextWithAssociatedCurves
  = WipCompositeTextWithAssociatedCurves
      { name :: !(WipLabel)
      , collectedText :: !(S.SmallArray (Domain.TextOrCharacter))
      , associatedCurves :: !(A.PrimArray (M.Ref (Domain.Curve)))
      }

renderCompositeTextWithAssociatedCurves :: Span.RenderedStrings -> WipCompositeTextWithAssociatedCurves -> Domain.CompositeTextWithAssociatedCurves
renderCompositeTextWithAssociatedCurves strings (WipCompositeTextWithAssociatedCurves field_name field_collectedText field_associatedCurves) =
  Domain.CompositeTextWithAssociatedCurves (renderLabel strings field_name) (field_collectedText) (field_associatedCurves)

data WipCompositeTextWithBlankingBox
  = WipCompositeTextWithBlankingBox
      { name :: !(WipLabel)
      , collectedText :: !(S.SmallArray (Domain.TextOrCharacter))
      , blanking :: !(M.Ref (Domain.PlanarBox))
      }

renderCompositeTextWithBlankingBox :: Span.RenderedStrings -> WipCompositeTextWithBlankingBox -> Domain.CompositeTextWithBlankingBox
renderCompositeTextWithBlankingBox strings (WipCompositeTextWithBlankingBox field_name field_collectedText field_blanking) =
  Domain.CompositeTextWithBlankingBox (renderLabel strings field_name) (field_collectedText) (field_blanking)

data WipCompositeTextWithExtent
  = WipCompositeTextWithExtent
      { name :: !(WipLabel)
      , collectedText :: !(S.SmallArray (Domain.TextOrCharacter))
      , extent :: !(M.Ref (Domain.PlanarExtent))
      }

renderCompositeTextWithExtent :: Span.RenderedStrings -> WipCompositeTextWithExtent -> Domain.CompositeTextWithExtent
renderCompositeTextWithExtent strings (WipCompositeTextWithExtent field_name field_collectedText field_extent) =
  Domain.CompositeTextWithExtent (renderLabel strings field_name) (field_collectedText) (field_extent)

data WipCompoundFeature
  = WipCompoundFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderCompoundFeature :: Span.RenderedStrings -> WipCompoundFeature -> Domain.CompoundFeature
renderCompoundFeature strings (WipCompoundFeature field_name field_description) =
  Domain.CompoundFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipCompoundRepresentationItem
  = WipCompoundRepresentationItem
      { name :: !(WipLabel)
      , itemElement :: !(Domain.CompoundItemDefinition)
      }

renderCompoundRepresentationItem :: Span.RenderedStrings -> WipCompoundRepresentationItem -> Domain.CompoundRepresentationItem
renderCompoundRepresentationItem strings (WipCompoundRepresentationItem field_name field_itemElement) =
  Domain.CompoundRepresentationItem (renderLabel strings field_name) (field_itemElement)

data WipCompoundShapeRepresentation
  = WipCompoundShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderCompoundShapeRepresentation :: Span.RenderedStrings -> WipCompoundShapeRepresentation -> Domain.CompoundShapeRepresentation
renderCompoundShapeRepresentation strings (WipCompoundShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.CompoundShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipConcatExpression = Domain.ConcatExpression
renderConcatExpression :: Span.RenderedStrings -> WipConcatExpression -> Domain.ConcatExpression
renderConcatExpression _ value = value

data WipConcentricityTolerance
  = WipConcentricityTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderConcentricityTolerance :: Span.RenderedStrings -> WipConcentricityTolerance -> Domain.ConcentricityTolerance
renderConcentricityTolerance strings (WipConcentricityTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.ConcentricityTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipConceptFeatureOperator
  = WipConceptFeatureOperator
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderConceptFeatureOperator :: Span.RenderedStrings -> WipConceptFeatureOperator -> Domain.ConceptFeatureOperator
renderConceptFeatureOperator strings (WipConceptFeatureOperator field_name field_description) =
  Domain.ConceptFeatureOperator (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipConceptFeatureRelationship
  = WipConceptFeatureRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      , relatedProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      }

renderConceptFeatureRelationship :: Span.RenderedStrings -> WipConceptFeatureRelationship -> Domain.ConceptFeatureRelationship
renderConceptFeatureRelationship strings (WipConceptFeatureRelationship field_name field_description field_relatingProductConceptFeature field_relatedProductConceptFeature) =
  Domain.ConceptFeatureRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductConceptFeature) (field_relatedProductConceptFeature)

data WipConceptFeatureRelationshipWithCondition
  = WipConceptFeatureRelationshipWithCondition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      , relatedProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      , conditionalOperator :: !(M.Ref (Domain.ConceptFeatureOperator))
      }

renderConceptFeatureRelationshipWithCondition :: Span.RenderedStrings -> WipConceptFeatureRelationshipWithCondition -> Domain.ConceptFeatureRelationshipWithCondition
renderConceptFeatureRelationshipWithCondition strings (WipConceptFeatureRelationshipWithCondition field_name field_description field_relatingProductConceptFeature field_relatedProductConceptFeature field_conditionalOperator) =
  Domain.ConceptFeatureRelationshipWithCondition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductConceptFeature) (field_relatedProductConceptFeature) (field_conditionalOperator)

data WipConditionalConceptFeature
  = WipConditionalConceptFeature
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , condition :: !(M.Ref (Domain.ConceptFeatureRelationshipWithCondition))
      }

renderConditionalConceptFeature :: Span.RenderedStrings -> WipConditionalConceptFeature -> Domain.ConditionalConceptFeature
renderConditionalConceptFeature strings (WipConditionalConceptFeature field_id field_name field_description field_condition) =
  Domain.ConditionalConceptFeature (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_condition)

data WipConfigurableItem
  = WipConfigurableItem
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemConcept :: !(M.Ref (Domain.ProductConcept))
      , purpose :: !(P.Maybe (WipLabel))
      , itemConceptFeature :: !(A.PrimArray (M.Ref (Domain.ProductConceptFeatureAssociation)))
      }

renderConfigurableItem :: Span.RenderedStrings -> WipConfigurableItem -> Domain.ConfigurableItem
renderConfigurableItem strings (WipConfigurableItem field_id field_name field_description field_itemConcept field_purpose field_itemConceptFeature) =
  Domain.ConfigurableItem (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConcept) (case field_purpose of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (field_itemConceptFeature)

type WipConfigurationDefinition = Domain.ConfigurationDefinition
renderConfigurationDefinition :: Span.RenderedStrings -> WipConfigurationDefinition -> Domain.ConfigurationDefinition
renderConfigurationDefinition _ value = value

type WipConfigurationDesign = Domain.ConfigurationDesign
renderConfigurationDesign :: Span.RenderedStrings -> WipConfigurationDesign -> Domain.ConfigurationDesign
renderConfigurationDesign _ value = value

data WipConfigurationEffectivity
  = WipConfigurationEffectivity
      { id :: !(WipIdentifier)
      , usage :: !(M.Ref (Domain.ProductDefinitionRelationship))
      , configuration :: !(M.Ref (Domain.ConfigurationDesign))
      }

renderConfigurationEffectivity :: Span.RenderedStrings -> WipConfigurationEffectivity -> Domain.ConfigurationEffectivity
renderConfigurationEffectivity strings (WipConfigurationEffectivity field_id field_usage field_configuration) =
  Domain.ConfigurationEffectivity (renderIdentifier strings field_id) (field_usage) (field_configuration)

type WipConfigurationInterpolation = Domain.ConfigurationInterpolation
renderConfigurationInterpolation :: Span.RenderedStrings -> WipConfigurationInterpolation -> Domain.ConfigurationInterpolation
renderConfigurationInterpolation _ value = value

data WipConfigurationItem
  = WipConfigurationItem
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemConcept :: !(M.Ref (Domain.ProductConcept))
      , purpose :: !(P.Maybe (WipLabel))
      }

renderConfigurationItem :: Span.RenderedStrings -> WipConfigurationItem -> Domain.ConfigurationItem
renderConfigurationItem strings (WipConfigurationItem field_id field_name field_description field_itemConcept field_purpose) =
  Domain.ConfigurationItem (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConcept) (case field_purpose of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

type WipConfiguredEffectivityAssignment = Domain.ConfiguredEffectivityAssignment
renderConfiguredEffectivityAssignment :: Span.RenderedStrings -> WipConfiguredEffectivityAssignment -> Domain.ConfiguredEffectivityAssignment
renderConfiguredEffectivityAssignment _ value = value

type WipConfiguredEffectivityContextAssignment = Domain.ConfiguredEffectivityContextAssignment
renderConfiguredEffectivityContextAssignment :: Span.RenderedStrings -> WipConfiguredEffectivityContextAssignment -> Domain.ConfiguredEffectivityContextAssignment
renderConfiguredEffectivityContextAssignment _ value = value

data WipConic
  = WipConic
      { name :: !(WipLabel)
      , position :: !(Domain.Axis2Placement)
      }

renderConic :: Span.RenderedStrings -> WipConic -> Domain.Conic
renderConic strings (WipConic field_name field_position) =
  Domain.Conic (renderLabel strings field_name) (field_position)

data WipConicalSurface
  = WipConicalSurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , radius :: !(Domain.LengthMeasure)
      , semiAngle :: !(Domain.PlaneAngleMeasure)
      }

renderConicalSurface :: Span.RenderedStrings -> WipConicalSurface -> Domain.ConicalSurface
renderConicalSurface strings (WipConicalSurface field_name field_position field_radius field_semiAngle) =
  Domain.ConicalSurface (renderLabel strings field_name) (field_position) (field_radius) (field_semiAngle)

data WipConnectedEdgeSet
  = WipConnectedEdgeSet
      { name :: !(WipLabel)
      , cesEdges :: !(A.PrimArray (M.Ref (Domain.Edge)))
      }

renderConnectedEdgeSet :: Span.RenderedStrings -> WipConnectedEdgeSet -> Domain.ConnectedEdgeSet
renderConnectedEdgeSet strings (WipConnectedEdgeSet field_name field_cesEdges) =
  Domain.ConnectedEdgeSet (renderLabel strings field_name) (field_cesEdges)

data WipConnectedFaceSet
  = WipConnectedFaceSet
      { name :: !(WipLabel)
      , cfsFaces :: !(A.PrimArray (M.Ref (Domain.Face)))
      }

renderConnectedFaceSet :: Span.RenderedStrings -> WipConnectedFaceSet -> Domain.ConnectedFaceSet
renderConnectedFaceSet strings (WipConnectedFaceSet field_name field_cfsFaces) =
  Domain.ConnectedFaceSet (renderLabel strings field_name) (field_cfsFaces)

data WipConnectedFaceSubSet
  = WipConnectedFaceSubSet
      { name :: !(WipLabel)
      , cfsFaces :: !(A.PrimArray (M.Ref (Domain.Face)))
      , parentFaceSet :: !(M.Ref (Domain.ConnectedFaceSet))
      }

renderConnectedFaceSubSet :: Span.RenderedStrings -> WipConnectedFaceSubSet -> Domain.ConnectedFaceSubSet
renderConnectedFaceSubSet strings (WipConnectedFaceSubSet field_name field_cfsFaces field_parentFaceSet) =
  Domain.ConnectedFaceSubSet (renderLabel strings field_name) (field_cfsFaces) (field_parentFaceSet)

data WipConstructiveGeometryRepresentation
  = WipConstructiveGeometryRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderConstructiveGeometryRepresentation :: Span.RenderedStrings -> WipConstructiveGeometryRepresentation -> Domain.ConstructiveGeometryRepresentation
renderConstructiveGeometryRepresentation strings (WipConstructiveGeometryRepresentation field_name field_items field_contextOfItems) =
  Domain.ConstructiveGeometryRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipConstructiveGeometryRepresentationRelationship
  = WipConstructiveGeometryRepresentationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(M.Ref (Domain.Representation))
      }

renderConstructiveGeometryRepresentationRelationship :: Span.RenderedStrings -> WipConstructiveGeometryRepresentationRelationship -> Domain.ConstructiveGeometryRepresentationRelationship
renderConstructiveGeometryRepresentationRelationship strings (WipConstructiveGeometryRepresentationRelationship field_name field_description field_rep1 field_rep2) =
  Domain.ConstructiveGeometryRepresentationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2)

data WipContactRatioRepresentation
  = WipContactRatioRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderContactRatioRepresentation :: Span.RenderedStrings -> WipContactRatioRepresentation -> Domain.ContactRatioRepresentation
renderContactRatioRepresentation strings (WipContactRatioRepresentation field_name field_items field_contextOfItems) =
  Domain.ContactRatioRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipContextDependentInvisibility = Domain.ContextDependentInvisibility
renderContextDependentInvisibility :: Span.RenderedStrings -> WipContextDependentInvisibility -> Domain.ContextDependentInvisibility
renderContextDependentInvisibility _ value = value

data WipContextDependentOverRidingStyledItem
  = WipContextDependentOverRidingStyledItem
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      , overRiddenStyle :: !(M.Ref (Domain.StyledItem))
      , styleContext :: !(S.SmallArray (Domain.StyleContextSelect))
      }

renderContextDependentOverRidingStyledItem :: Span.RenderedStrings -> WipContextDependentOverRidingStyledItem -> Domain.ContextDependentOverRidingStyledItem
renderContextDependentOverRidingStyledItem strings (WipContextDependentOverRidingStyledItem field_name field_styles field_item field_overRiddenStyle field_styleContext) =
  Domain.ContextDependentOverRidingStyledItem (renderLabel strings field_name) (field_styles) (field_item) (field_overRiddenStyle) (field_styleContext)

type WipContextDependentShapeRepresentation = Domain.ContextDependentShapeRepresentation
renderContextDependentShapeRepresentation :: Span.RenderedStrings -> WipContextDependentShapeRepresentation -> Domain.ContextDependentShapeRepresentation
renderContextDependentShapeRepresentation _ value = value

data WipContextDependentUnit
  = WipContextDependentUnit
      { dimensions :: !(M.Ref (Domain.DimensionalExponents))
      , name :: !(WipLabel)
      }

renderContextDependentUnit :: Span.RenderedStrings -> WipContextDependentUnit -> Domain.ContextDependentUnit
renderContextDependentUnit strings (WipContextDependentUnit field_dimensions field_name) =
  Domain.ContextDependentUnit (field_dimensions) (renderLabel strings field_name)

data WipContract
  = WipContract
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , kind :: !(M.Ref (Domain.ContractType))
      }

renderContract :: Span.RenderedStrings -> WipContract -> Domain.Contract
renderContract strings (WipContract field_name field_purpose field_kind) =
  Domain.Contract (renderLabel strings field_name) (renderText strings field_purpose) (field_kind)

type WipContractAssignment = Domain.ContractAssignment
renderContractAssignment :: Span.RenderedStrings -> WipContractAssignment -> Domain.ContractAssignment
renderContractAssignment _ value = value

data WipContractType
  = WipContractType
      { description :: !(WipLabel)
      }

renderContractType :: Span.RenderedStrings -> WipContractType -> Domain.ContractType
renderContractType strings (WipContractType field_description) =
  Domain.ContractType (renderLabel strings field_description)

data WipConversionBasedUnit
  = WipConversionBasedUnit
      { name :: !(WipLabel)
      , conversionFactor :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderConversionBasedUnit :: Span.RenderedStrings -> WipConversionBasedUnit -> Domain.ConversionBasedUnit
renderConversionBasedUnit strings (WipConversionBasedUnit field_name field_conversionFactor) =
  Domain.ConversionBasedUnit (renderLabel strings field_name) (field_conversionFactor)

type WipCoordinatedUniversalTimeOffset = Domain.CoordinatedUniversalTimeOffset
renderCoordinatedUniversalTimeOffset :: Span.RenderedStrings -> WipCoordinatedUniversalTimeOffset -> Domain.CoordinatedUniversalTimeOffset
renderCoordinatedUniversalTimeOffset _ value = value

type WipCosFunction = Domain.CosFunction
renderCosFunction :: Span.RenderedStrings -> WipCosFunction -> Domain.CosFunction
renderCosFunction _ value = value

data WipCsgShapeRepresentation
  = WipCsgShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderCsgShapeRepresentation :: Span.RenderedStrings -> WipCsgShapeRepresentation -> Domain.CsgShapeRepresentation
renderCsgShapeRepresentation strings (WipCsgShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.CsgShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipCsgSolid
  = WipCsgSolid
      { name :: !(WipLabel)
      , treeRootExpression :: !(Domain.CsgSelect)
      }

renderCsgSolid :: Span.RenderedStrings -> WipCsgSolid -> Domain.CsgSolid
renderCsgSolid strings (WipCsgSolid field_name field_treeRootExpression) =
  Domain.CsgSolid (renderLabel strings field_name) (field_treeRootExpression)

data WipCurve
  = WipCurve
      { name :: !(WipLabel)
      }

renderCurve :: Span.RenderedStrings -> WipCurve -> Domain.Curve
renderCurve strings (WipCurve field_name) =
  Domain.Curve (renderLabel strings field_name)

data WipCurveBoundedSurface
  = WipCurveBoundedSurface
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , boundaries :: !(A.PrimArray (M.Ref (Domain.BoundaryCurve)))
      , implicitOuter :: !(P.Bool)
      }

renderCurveBoundedSurface :: Span.RenderedStrings -> WipCurveBoundedSurface -> Domain.CurveBoundedSurface
renderCurveBoundedSurface strings (WipCurveBoundedSurface field_name field_basisSurface field_boundaries field_implicitOuter) =
  Domain.CurveBoundedSurface (renderLabel strings field_name) (field_basisSurface) (field_boundaries) (field_implicitOuter)

data WipCurveDimension
  = WipCurveDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderCurveDimension :: Span.RenderedStrings -> WipCurveDimension -> Domain.CurveDimension
renderCurveDimension strings (WipCurveDimension field_name field_contents) =
  Domain.CurveDimension (renderLabel strings field_name) (field_contents)

data WipCurveReplica
  = WipCurveReplica
      { name :: !(WipLabel)
      , parentCurve :: !(M.Ref (Domain.Curve))
      , transformation :: !(M.Ref (Domain.CartesianTransformationOperator))
      }

renderCurveReplica :: Span.RenderedStrings -> WipCurveReplica -> Domain.CurveReplica
renderCurveReplica strings (WipCurveReplica field_name field_parentCurve field_transformation) =
  Domain.CurveReplica (renderLabel strings field_name) (field_parentCurve) (field_transformation)

data WipCurveStyle
  = WipCurveStyle
      { name :: !(WipLabel)
      , curveFont :: !(Domain.CurveFontOrScaledCurveFontSelect)
      , curveWidth :: !(WipSizeSelect)
      , curveColour :: !(M.Ref (Domain.Colour))
      }

renderCurveStyle :: Span.RenderedStrings -> WipCurveStyle -> Domain.CurveStyle
renderCurveStyle strings (WipCurveStyle field_name field_curveFont field_curveWidth field_curveColour) =
  Domain.CurveStyle (renderLabel strings field_name) (field_curveFont) (renderSizeSelect strings field_curveWidth) (field_curveColour)

data WipCurveStyleFont
  = WipCurveStyleFont
      { name :: !(WipLabel)
      , patternList :: !(A.PrimArray (M.Ref (Domain.CurveStyleFontPattern)))
      }

renderCurveStyleFont :: Span.RenderedStrings -> WipCurveStyleFont -> Domain.CurveStyleFont
renderCurveStyleFont strings (WipCurveStyleFont field_name field_patternList) =
  Domain.CurveStyleFont (renderLabel strings field_name) (field_patternList)

type WipCurveStyleFontPattern = Domain.CurveStyleFontPattern
renderCurveStyleFontPattern :: Span.RenderedStrings -> WipCurveStyleFontPattern -> Domain.CurveStyleFontPattern
renderCurveStyleFontPattern _ value = value

type WipCurveStyleRendering = Domain.CurveStyleRendering
renderCurveStyleRendering :: Span.RenderedStrings -> WipCurveStyleRendering -> Domain.CurveStyleRendering
renderCurveStyleRendering _ value = value

data WipCurveSweptSolidShapeRepresentation
  = WipCurveSweptSolidShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderCurveSweptSolidShapeRepresentation :: Span.RenderedStrings -> WipCurveSweptSolidShapeRepresentation -> Domain.CurveSweptSolidShapeRepresentation
renderCurveSweptSolidShapeRepresentation strings (WipCurveSweptSolidShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.CurveSweptSolidShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipCylindricalPair
  = WipCylindricalPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderCylindricalPair :: Span.RenderedStrings -> WipCylindricalPair -> Domain.CylindricalPair
renderCylindricalPair strings (WipCylindricalPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.CylindricalPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipCylindricalPairRange = Domain.CylindricalPairRange
renderCylindricalPairRange :: Span.RenderedStrings -> WipCylindricalPairRange -> Domain.CylindricalPairRange
renderCylindricalPairRange _ value = value

type WipCylindricalPairValue = Domain.CylindricalPairValue
renderCylindricalPairValue :: Span.RenderedStrings -> WipCylindricalPairValue -> Domain.CylindricalPairValue
renderCylindricalPairValue _ value = value

data WipCylindricalSurface
  = WipCylindricalSurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , radius :: !(Domain.PositiveLengthMeasure)
      }

renderCylindricalSurface :: Span.RenderedStrings -> WipCylindricalSurface -> Domain.CylindricalSurface
renderCylindricalSurface strings (WipCylindricalSurface field_name field_position field_radius) =
  Domain.CylindricalSurface (renderLabel strings field_name) (field_position) (field_radius)

data WipCylindricityTolerance
  = WipCylindricityTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderCylindricityTolerance :: Span.RenderedStrings -> WipCylindricityTolerance -> Domain.CylindricityTolerance
renderCylindricityTolerance strings (WipCylindricityTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.CylindricityTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

data WipDataEnvironment
  = WipDataEnvironment
      { name :: !(WipLabel)
      , description :: !(WipText)
      , elements :: !(A.PrimArray (M.Ref (Domain.PropertyDefinitionRepresentation)))
      }

renderDataEnvironment :: Span.RenderedStrings -> WipDataEnvironment -> Domain.DataEnvironment
renderDataEnvironment strings (WipDataEnvironment field_name field_description field_elements) =
  Domain.DataEnvironment (renderLabel strings field_name) (renderText strings field_description) (field_elements)

type WipDate = Domain.Date
renderDate :: Span.RenderedStrings -> WipDate -> Domain.Date
renderDate _ value = value

type WipDateAndTime = Domain.DateAndTime
renderDateAndTime :: Span.RenderedStrings -> WipDateAndTime -> Domain.DateAndTime
renderDateAndTime _ value = value

type WipDateAndTimeAssignment = Domain.DateAndTimeAssignment
renderDateAndTimeAssignment :: Span.RenderedStrings -> WipDateAndTimeAssignment -> Domain.DateAndTimeAssignment
renderDateAndTimeAssignment _ value = value

type WipDateAssignment = Domain.DateAssignment
renderDateAssignment :: Span.RenderedStrings -> WipDateAssignment -> Domain.DateAssignment
renderDateAssignment _ value = value

data WipDateRole
  = WipDateRole
      { name :: !(WipLabel)
      }

renderDateRole :: Span.RenderedStrings -> WipDateRole -> Domain.DateRole
renderDateRole strings (WipDateRole field_name) =
  Domain.DateRole (renderLabel strings field_name)

data WipDateTimeRole
  = WipDateTimeRole
      { name :: !(WipLabel)
      }

renderDateTimeRole :: Span.RenderedStrings -> WipDateTimeRole -> Domain.DateTimeRole
renderDateTimeRole strings (WipDateTimeRole field_name) =
  Domain.DateTimeRole (renderLabel strings field_name)

data WipDatedEffectivity
  = WipDatedEffectivity
      { id :: !(WipIdentifier)
      , effectivityEndDate :: !(P.Maybe (Domain.DateTimeOrEventOccurrence))
      , effectivityStartDate :: !(Domain.DateTimeOrEventOccurrence)
      }

renderDatedEffectivity :: Span.RenderedStrings -> WipDatedEffectivity -> Domain.DatedEffectivity
renderDatedEffectivity strings (WipDatedEffectivity field_id field_effectivityEndDate field_effectivityStartDate) =
  Domain.DatedEffectivity (renderIdentifier strings field_id) (field_effectivityEndDate) (field_effectivityStartDate)

data WipDatum
  = WipDatum
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , identification :: !(WipIdentifier)
      }

renderDatum :: Span.RenderedStrings -> WipDatum -> Domain.Datum
renderDatum strings (WipDatum field_name field_description field_ofShape field_productDefinitional field_identification) =
  Domain.Datum (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (renderIdentifier strings field_identification)

data WipDatumFeature
  = WipDatumFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderDatumFeature :: Span.RenderedStrings -> WipDatumFeature -> Domain.DatumFeature
renderDatumFeature strings (WipDatumFeature field_name field_description field_ofShape field_productDefinitional) =
  Domain.DatumFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipDatumFeatureCallout
  = WipDatumFeatureCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDatumFeatureCallout :: Span.RenderedStrings -> WipDatumFeatureCallout -> Domain.DatumFeatureCallout
renderDatumFeatureCallout strings (WipDatumFeatureCallout field_name field_contents) =
  Domain.DatumFeatureCallout (renderLabel strings field_name) (field_contents)

type WipDatumReference = Domain.DatumReference
renderDatumReference :: Span.RenderedStrings -> WipDatumReference -> Domain.DatumReference
renderDatumReference _ value = value

data WipDatumTarget
  = WipDatumTarget
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , targetId :: !(WipIdentifier)
      }

renderDatumTarget :: Span.RenderedStrings -> WipDatumTarget -> Domain.DatumTarget
renderDatumTarget strings (WipDatumTarget field_name field_description field_ofShape field_productDefinitional field_targetId) =
  Domain.DatumTarget (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (renderIdentifier strings field_targetId)

data WipDatumTargetCallout
  = WipDatumTargetCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDatumTargetCallout :: Span.RenderedStrings -> WipDatumTargetCallout -> Domain.DatumTargetCallout
renderDatumTargetCallout strings (WipDatumTargetCallout field_name field_contents) =
  Domain.DatumTargetCallout (renderLabel strings field_name) (field_contents)

data WipDefaultToleranceTable
  = WipDefaultToleranceTable
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDefaultToleranceTable :: Span.RenderedStrings -> WipDefaultToleranceTable -> Domain.DefaultToleranceTable
renderDefaultToleranceTable strings (WipDefaultToleranceTable field_name field_items field_contextOfItems) =
  Domain.DefaultToleranceTable (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDefaultToleranceTableCell
  = WipDefaultToleranceTableCell
      { name :: !(WipLabel)
      , itemElement :: !(Domain.CompoundItemDefinition)
      }

renderDefaultToleranceTableCell :: Span.RenderedStrings -> WipDefaultToleranceTableCell -> Domain.DefaultToleranceTableCell
renderDefaultToleranceTableCell strings (WipDefaultToleranceTableCell field_name field_itemElement) =
  Domain.DefaultToleranceTableCell (renderLabel strings field_name) (field_itemElement)

data WipDefinedCharacterGlyph
  = WipDefinedCharacterGlyph
      { name :: !(WipLabel)
      , definition :: !(Domain.DefinedGlyphSelect)
      , placement :: !(Domain.Axis2Placement)
      }

renderDefinedCharacterGlyph :: Span.RenderedStrings -> WipDefinedCharacterGlyph -> Domain.DefinedCharacterGlyph
renderDefinedCharacterGlyph strings (WipDefinedCharacterGlyph field_name field_definition field_placement) =
  Domain.DefinedCharacterGlyph (renderLabel strings field_name) (field_definition) (field_placement)

type WipDefinedFunction = Domain.DefinedFunction
renderDefinedFunction :: Span.RenderedStrings -> WipDefinedFunction -> Domain.DefinedFunction
renderDefinedFunction _ value = value

data WipDefinedSymbol
  = WipDefinedSymbol
      { name :: !(WipLabel)
      , definition :: !(Domain.DefinedSymbolSelect)
      , target :: !(M.Ref (Domain.SymbolTarget))
      }

renderDefinedSymbol :: Span.RenderedStrings -> WipDefinedSymbol -> Domain.DefinedSymbol
renderDefinedSymbol strings (WipDefinedSymbol field_name field_definition field_target) =
  Domain.DefinedSymbol (renderLabel strings field_name) (field_definition) (field_target)

data WipDefinitionalRepresentation
  = WipDefinitionalRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDefinitionalRepresentation :: Span.RenderedStrings -> WipDefinitionalRepresentation -> Domain.DefinitionalRepresentation
renderDefinitionalRepresentation strings (WipDefinitionalRepresentation field_name field_items field_contextOfItems) =
  Domain.DefinitionalRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDegeneratePcurve
  = WipDegeneratePcurve
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , referenceToCurve :: !(M.Ref (Domain.DefinitionalRepresentation))
      }

renderDegeneratePcurve :: Span.RenderedStrings -> WipDegeneratePcurve -> Domain.DegeneratePcurve
renderDegeneratePcurve strings (WipDegeneratePcurve field_name field_basisSurface field_referenceToCurve) =
  Domain.DegeneratePcurve (renderLabel strings field_name) (field_basisSurface) (field_referenceToCurve)

data WipDegenerateToroidalSurface
  = WipDegenerateToroidalSurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , majorRadius :: !(Domain.PositiveLengthMeasure)
      , minorRadius :: !(Domain.PositiveLengthMeasure)
      , selectOuter :: !(P.Bool)
      }

renderDegenerateToroidalSurface :: Span.RenderedStrings -> WipDegenerateToroidalSurface -> Domain.DegenerateToroidalSurface
renderDegenerateToroidalSurface strings (WipDegenerateToroidalSurface field_name field_position field_majorRadius field_minorRadius field_selectOuter) =
  Domain.DegenerateToroidalSurface (renderLabel strings field_name) (field_position) (field_majorRadius) (field_minorRadius) (field_selectOuter)

data WipDerivedShapeAspect
  = WipDerivedShapeAspect
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderDerivedShapeAspect :: Span.RenderedStrings -> WipDerivedShapeAspect -> Domain.DerivedShapeAspect
renderDerivedShapeAspect strings (WipDerivedShapeAspect field_name field_description field_ofShape field_productDefinitional) =
  Domain.DerivedShapeAspect (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

type WipDerivedUnit = Domain.DerivedUnit
renderDerivedUnit :: Span.RenderedStrings -> WipDerivedUnit -> Domain.DerivedUnit
renderDerivedUnit _ value = value

type WipDerivedUnitElement = Domain.DerivedUnitElement
renderDerivedUnitElement :: Span.RenderedStrings -> WipDerivedUnitElement -> Domain.DerivedUnitElement
renderDerivedUnitElement _ value = value

type WipDerivedUnitVariable = Domain.DerivedUnitVariable
renderDerivedUnitVariable :: Span.RenderedStrings -> WipDerivedUnitVariable -> Domain.DerivedUnitVariable
renderDerivedUnitVariable _ value = value

data WipDescriptionAttribute
  = WipDescriptionAttribute
      { attributeValue :: !(WipText)
      , describedItem :: !(Domain.DescriptionAttributeSelect)
      }

renderDescriptionAttribute :: Span.RenderedStrings -> WipDescriptionAttribute -> Domain.DescriptionAttribute
renderDescriptionAttribute strings (WipDescriptionAttribute field_attributeValue field_describedItem) =
  Domain.DescriptionAttribute (renderText strings field_attributeValue) (field_describedItem)

data WipDescriptiveRepresentationItem
  = WipDescriptiveRepresentationItem
      { name :: !(WipLabel)
      , description :: !(WipText)
      }

renderDescriptiveRepresentationItem :: Span.RenderedStrings -> WipDescriptiveRepresentationItem -> Domain.DescriptiveRepresentationItem
renderDescriptiveRepresentationItem strings (WipDescriptiveRepresentationItem field_name field_description) =
  Domain.DescriptiveRepresentationItem (renderLabel strings field_name) (renderText strings field_description)

data WipDiameterDimension
  = WipDiameterDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDiameterDimension :: Span.RenderedStrings -> WipDiameterDimension -> Domain.DiameterDimension
renderDiameterDimension strings (WipDiameterDimension field_name field_contents) =
  Domain.DiameterDimension (renderLabel strings field_name) (field_contents)

data WipDimensionCallout
  = WipDimensionCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDimensionCallout :: Span.RenderedStrings -> WipDimensionCallout -> Domain.DimensionCallout
renderDimensionCallout strings (WipDimensionCallout field_name field_contents) =
  Domain.DimensionCallout (renderLabel strings field_name) (field_contents)

data WipDimensionCalloutComponentRelationship
  = WipDimensionCalloutComponentRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      , relatedDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      }

renderDimensionCalloutComponentRelationship :: Span.RenderedStrings -> WipDimensionCalloutComponentRelationship -> Domain.DimensionCalloutComponentRelationship
renderDimensionCalloutComponentRelationship strings (WipDimensionCalloutComponentRelationship field_name field_description field_relatingDraughtingCallout field_relatedDraughtingCallout) =
  Domain.DimensionCalloutComponentRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingDraughtingCallout) (field_relatedDraughtingCallout)

data WipDimensionCalloutRelationship
  = WipDimensionCalloutRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      , relatedDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      }

renderDimensionCalloutRelationship :: Span.RenderedStrings -> WipDimensionCalloutRelationship -> Domain.DimensionCalloutRelationship
renderDimensionCalloutRelationship strings (WipDimensionCalloutRelationship field_name field_description field_relatingDraughtingCallout field_relatedDraughtingCallout) =
  Domain.DimensionCalloutRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingDraughtingCallout) (field_relatedDraughtingCallout)

data WipDimensionCurve
  = WipDimensionCurve
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.Curve))
      }

renderDimensionCurve :: Span.RenderedStrings -> WipDimensionCurve -> Domain.DimensionCurve
renderDimensionCurve strings (WipDimensionCurve field_name field_styles field_item) =
  Domain.DimensionCurve (renderLabel strings field_name) (field_styles) (field_item)

data WipDimensionCurveDirectedCallout
  = WipDimensionCurveDirectedCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDimensionCurveDirectedCallout :: Span.RenderedStrings -> WipDimensionCurveDirectedCallout -> Domain.DimensionCurveDirectedCallout
renderDimensionCurveDirectedCallout strings (WipDimensionCurveDirectedCallout field_name field_contents) =
  Domain.DimensionCurveDirectedCallout (renderLabel strings field_name) (field_contents)

data WipDimensionCurveTerminator
  = WipDimensionCurveTerminator
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationSymbolOccurrenceItem)
      , annotatedCurve :: !(M.Ref (Domain.AnnotationCurveOccurrence))
      , role_ :: !(Domain.DimensionExtentUsage)
      }

renderDimensionCurveTerminator :: Span.RenderedStrings -> WipDimensionCurveTerminator -> Domain.DimensionCurveTerminator
renderDimensionCurveTerminator strings (WipDimensionCurveTerminator field_name field_styles field_item field_annotatedCurve field_role_) =
  Domain.DimensionCurveTerminator (renderLabel strings field_name) (field_styles) (field_item) (field_annotatedCurve) (field_role_)

data WipDimensionPair
  = WipDimensionPair
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      , relatedDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      }

renderDimensionPair :: Span.RenderedStrings -> WipDimensionPair -> Domain.DimensionPair
renderDimensionPair strings (WipDimensionPair field_name field_description field_relatingDraughtingCallout field_relatedDraughtingCallout) =
  Domain.DimensionPair (renderLabel strings field_name) (renderText strings field_description) (field_relatingDraughtingCallout) (field_relatedDraughtingCallout)

type WipDimensionRelatedToleranceZoneElement = Domain.DimensionRelatedToleranceZoneElement
renderDimensionRelatedToleranceZoneElement :: Span.RenderedStrings -> WipDimensionRelatedToleranceZoneElement -> Domain.DimensionRelatedToleranceZoneElement
renderDimensionRelatedToleranceZoneElement _ value = value

data WipDimensionTextAssociativity
  = WipDimensionTextAssociativity
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , mappingSource :: !(M.Ref (Domain.RepresentationMap))
      , mappingTarget :: !(M.Ref (Domain.RepresentationItem))
      }

renderDimensionTextAssociativity :: Span.RenderedStrings -> WipDimensionTextAssociativity -> Domain.DimensionTextAssociativity
renderDimensionTextAssociativity strings (WipDimensionTextAssociativity field_name field_literal field_placement field_alignment field_path field_font field_mappingSource field_mappingTarget) =
  Domain.DimensionTextAssociativity (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (field_mappingSource) (field_mappingTarget)

type WipDimensionalCharacteristicRepresentation = Domain.DimensionalCharacteristicRepresentation
renderDimensionalCharacteristicRepresentation :: Span.RenderedStrings -> WipDimensionalCharacteristicRepresentation -> Domain.DimensionalCharacteristicRepresentation
renderDimensionalCharacteristicRepresentation _ value = value

type WipDimensionalExponents = Domain.DimensionalExponents
renderDimensionalExponents :: Span.RenderedStrings -> WipDimensionalExponents -> Domain.DimensionalExponents
renderDimensionalExponents _ value = value

data WipDimensionalLocation
  = WipDimensionalLocation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderDimensionalLocation :: Span.RenderedStrings -> WipDimensionalLocation -> Domain.DimensionalLocation
renderDimensionalLocation strings (WipDimensionalLocation field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.DimensionalLocation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipDimensionalLocationWithPath
  = WipDimensionalLocationWithPath
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , path :: !(M.Ref (Domain.ShapeAspect))
      }

renderDimensionalLocationWithPath :: Span.RenderedStrings -> WipDimensionalLocationWithPath -> Domain.DimensionalLocationWithPath
renderDimensionalLocationWithPath strings (WipDimensionalLocationWithPath field_name field_description field_relatingShapeAspect field_relatedShapeAspect field_path) =
  Domain.DimensionalLocationWithPath (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect) (field_path)

data WipDimensionalSize
  = WipDimensionalSize
      { appliesTo :: !(M.Ref (Domain.ShapeAspect))
      , name :: !(WipLabel)
      }

renderDimensionalSize :: Span.RenderedStrings -> WipDimensionalSize -> Domain.DimensionalSize
renderDimensionalSize strings (WipDimensionalSize field_appliesTo field_name) =
  Domain.DimensionalSize (field_appliesTo) (renderLabel strings field_name)

data WipDimensionalSizeWithPath
  = WipDimensionalSizeWithPath
      { appliesTo :: !(M.Ref (Domain.ShapeAspect))
      , name :: !(WipLabel)
      , path :: !(M.Ref (Domain.ShapeAspect))
      }

renderDimensionalSizeWithPath :: Span.RenderedStrings -> WipDimensionalSizeWithPath -> Domain.DimensionalSizeWithPath
renderDimensionalSizeWithPath strings (WipDimensionalSizeWithPath field_appliesTo field_name field_path) =
  Domain.DimensionalSizeWithPath (field_appliesTo) (renderLabel strings field_name) (field_path)

data WipDirectedAction
  = WipDirectedAction
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      , directive :: !(M.Ref (Domain.ActionDirective))
      }

renderDirectedAction :: Span.RenderedStrings -> WipDirectedAction -> Domain.DirectedAction
renderDirectedAction strings (WipDirectedAction field_name field_description field_chosenMethod field_directive) =
  Domain.DirectedAction (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod) (field_directive)

data WipDirectedAngle
  = WipDirectedAngle
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderDirectedAngle :: Span.RenderedStrings -> WipDirectedAngle -> Domain.DirectedAngle
renderDirectedAngle strings (WipDirectedAngle field_name field_description field_ofShape field_productDefinitional) =
  Domain.DirectedAngle (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipDirectedDimensionalLocation
  = WipDirectedDimensionalLocation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderDirectedDimensionalLocation :: Span.RenderedStrings -> WipDirectedDimensionalLocation -> Domain.DirectedDimensionalLocation
renderDirectedDimensionalLocation strings (WipDirectedDimensionalLocation field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.DirectedDimensionalLocation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipDirection
  = WipDirection
      { name :: !(WipLabel)
      , directionRatios :: !(A.PrimArray (P.Double))
      }

renderDirection :: Span.RenderedStrings -> WipDirection -> Domain.Direction
renderDirection strings (WipDirection field_name field_directionRatios) =
  Domain.Direction (renderLabel strings field_name) (field_directionRatios)

data WipDirectionShapeRepresentation
  = WipDirectionShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDirectionShapeRepresentation :: Span.RenderedStrings -> WipDirectionShapeRepresentation -> Domain.DirectionShapeRepresentation
renderDirectionShapeRepresentation strings (WipDirectionShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.DirectionShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipDivExpression = Domain.DivExpression
renderDivExpression :: Span.RenderedStrings -> WipDivExpression -> Domain.DivExpression
renderDivExpression _ value = value

data WipDocument
  = WipDocument
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , kind :: !(M.Ref (Domain.DocumentType))
      }

renderDocument :: Span.RenderedStrings -> WipDocument -> Domain.Document
renderDocument strings (WipDocument field_id field_name field_description field_kind) =
  Domain.Document (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_kind)

data WipDocumentFile
  = WipDocumentFile
      { id :: !(WipIdentifier)
      , documentName :: !(WipLabel)
      , documentDescription :: !(P.Maybe (WipText))
      , kind :: !(M.Ref (Domain.DocumentType))
      , characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      }

renderDocumentFile :: Span.RenderedStrings -> WipDocumentFile -> Domain.DocumentFile
renderDocumentFile strings (WipDocumentFile field_id field_documentName field_documentDescription field_kind field_characterizedObjectName field_characterizedObjectDescription) =
  Domain.DocumentFile (renderIdentifier strings field_id) (renderLabel strings field_documentName) (case field_documentDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_kind) (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipDocumentProductAssociation
  = WipDocumentProductAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingDocument :: !(M.Ref (Domain.Document))
      , relatedProduct :: !(Domain.ProductOrFormationOrDefinition)
      }

renderDocumentProductAssociation :: Span.RenderedStrings -> WipDocumentProductAssociation -> Domain.DocumentProductAssociation
renderDocumentProductAssociation strings (WipDocumentProductAssociation field_name field_description field_relatingDocument field_relatedProduct) =
  Domain.DocumentProductAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingDocument) (field_relatedProduct)

data WipDocumentProductEquivalence
  = WipDocumentProductEquivalence
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingDocument :: !(M.Ref (Domain.Document))
      , relatedProduct :: !(Domain.ProductOrFormationOrDefinition)
      }

renderDocumentProductEquivalence :: Span.RenderedStrings -> WipDocumentProductEquivalence -> Domain.DocumentProductEquivalence
renderDocumentProductEquivalence strings (WipDocumentProductEquivalence field_name field_description field_relatingDocument field_relatedProduct) =
  Domain.DocumentProductEquivalence (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingDocument) (field_relatedProduct)

data WipDocumentReference
  = WipDocumentReference
      { assignedDocument :: !(M.Ref (Domain.Document))
      , source :: !(WipLabel)
      }

renderDocumentReference :: Span.RenderedStrings -> WipDocumentReference -> Domain.DocumentReference
renderDocumentReference strings (WipDocumentReference field_assignedDocument field_source) =
  Domain.DocumentReference (field_assignedDocument) (renderLabel strings field_source)

data WipDocumentRelationship
  = WipDocumentRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingDocument :: !(M.Ref (Domain.Document))
      , relatedDocument :: !(M.Ref (Domain.Document))
      }

renderDocumentRelationship :: Span.RenderedStrings -> WipDocumentRelationship -> Domain.DocumentRelationship
renderDocumentRelationship strings (WipDocumentRelationship field_name field_description field_relatingDocument field_relatedDocument) =
  Domain.DocumentRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingDocument) (field_relatedDocument)

data WipDocumentRepresentationType
  = WipDocumentRepresentationType
      { name :: !(WipLabel)
      , representedDocument :: !(M.Ref (Domain.Document))
      }

renderDocumentRepresentationType :: Span.RenderedStrings -> WipDocumentRepresentationType -> Domain.DocumentRepresentationType
renderDocumentRepresentationType strings (WipDocumentRepresentationType field_name field_representedDocument) =
  Domain.DocumentRepresentationType (renderLabel strings field_name) (field_representedDocument)

data WipDocumentType
  = WipDocumentType
      { productDataType :: !(WipLabel)
      }

renderDocumentType :: Span.RenderedStrings -> WipDocumentType -> Domain.DocumentType
renderDocumentType strings (WipDocumentType field_productDataType) =
  Domain.DocumentType (renderLabel strings field_productDataType)

data WipDocumentUsageConstraint
  = WipDocumentUsageConstraint
      { source :: !(M.Ref (Domain.Document))
      , subjectElement :: !(WipLabel)
      , subjectElementValue :: !(WipText)
      }

renderDocumentUsageConstraint :: Span.RenderedStrings -> WipDocumentUsageConstraint -> Domain.DocumentUsageConstraint
renderDocumentUsageConstraint strings (WipDocumentUsageConstraint field_source field_subjectElement field_subjectElementValue) =
  Domain.DocumentUsageConstraint (field_source) (renderLabel strings field_subjectElement) (renderText strings field_subjectElementValue)

type WipDocumentUsageConstraintAssignment = Domain.DocumentUsageConstraintAssignment
renderDocumentUsageConstraintAssignment :: Span.RenderedStrings -> WipDocumentUsageConstraintAssignment -> Domain.DocumentUsageConstraintAssignment
renderDocumentUsageConstraintAssignment _ value = value

data WipDocumentUsageRole
  = WipDocumentUsageRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderDocumentUsageRole :: Span.RenderedStrings -> WipDocumentUsageRole -> Domain.DocumentUsageRole
renderDocumentUsageRole strings (WipDocumentUsageRole field_name field_description) =
  Domain.DocumentUsageRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipDraughtingAnnotationOccurrence
  = WipDraughtingAnnotationOccurrence
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      }

renderDraughtingAnnotationOccurrence :: Span.RenderedStrings -> WipDraughtingAnnotationOccurrence -> Domain.DraughtingAnnotationOccurrence
renderDraughtingAnnotationOccurrence strings (WipDraughtingAnnotationOccurrence field_name field_styles field_item) =
  Domain.DraughtingAnnotationOccurrence (renderLabel strings field_name) (field_styles) (field_item)

data WipDraughtingCallout
  = WipDraughtingCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDraughtingCallout :: Span.RenderedStrings -> WipDraughtingCallout -> Domain.DraughtingCallout
renderDraughtingCallout strings (WipDraughtingCallout field_name field_contents) =
  Domain.DraughtingCallout (renderLabel strings field_name) (field_contents)

data WipDraughtingCalloutRelationship
  = WipDraughtingCalloutRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      , relatedDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      }

renderDraughtingCalloutRelationship :: Span.RenderedStrings -> WipDraughtingCalloutRelationship -> Domain.DraughtingCalloutRelationship
renderDraughtingCalloutRelationship strings (WipDraughtingCalloutRelationship field_name field_description field_relatingDraughtingCallout field_relatedDraughtingCallout) =
  Domain.DraughtingCalloutRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingDraughtingCallout) (field_relatedDraughtingCallout)

data WipDraughtingElements
  = WipDraughtingElements
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderDraughtingElements :: Span.RenderedStrings -> WipDraughtingElements -> Domain.DraughtingElements
renderDraughtingElements strings (WipDraughtingElements field_name field_contents) =
  Domain.DraughtingElements (renderLabel strings field_name) (field_contents)

data WipDraughtingModel
  = WipDraughtingModel
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDraughtingModel :: Span.RenderedStrings -> WipDraughtingModel -> Domain.DraughtingModel
renderDraughtingModel strings (WipDraughtingModel field_name field_items field_contextOfItems) =
  Domain.DraughtingModel (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDraughtingModelItemAssociation
  = WipDraughtingModelItemAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(M.Ref (Domain.ShapeAspect))
      , usedRepresentation :: !(M.Ref (Domain.DraughtingModel))
      , identifiedItem :: !(Domain.DraughtingModelItemAssociationSelect)
      }

renderDraughtingModelItemAssociation :: Span.RenderedStrings -> WipDraughtingModelItemAssociation -> Domain.DraughtingModelItemAssociation
renderDraughtingModelItemAssociation strings (WipDraughtingModelItemAssociation field_name field_description field_definition field_usedRepresentation field_identifiedItem) =
  Domain.DraughtingModelItemAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition) (field_usedRepresentation) (field_identifiedItem)

data WipDraughtingPreDefinedColour
  = WipDraughtingPreDefinedColour
      { name :: !(WipLabel)
      }

renderDraughtingPreDefinedColour :: Span.RenderedStrings -> WipDraughtingPreDefinedColour -> Domain.DraughtingPreDefinedColour
renderDraughtingPreDefinedColour strings (WipDraughtingPreDefinedColour field_name) =
  Domain.DraughtingPreDefinedColour (renderLabel strings field_name)

data WipDraughtingPreDefinedCurveFont
  = WipDraughtingPreDefinedCurveFont
      { name :: !(WipLabel)
      }

renderDraughtingPreDefinedCurveFont :: Span.RenderedStrings -> WipDraughtingPreDefinedCurveFont -> Domain.DraughtingPreDefinedCurveFont
renderDraughtingPreDefinedCurveFont strings (WipDraughtingPreDefinedCurveFont field_name) =
  Domain.DraughtingPreDefinedCurveFont (renderLabel strings field_name)

data WipDraughtingPreDefinedTextFont
  = WipDraughtingPreDefinedTextFont
      { name :: !(WipLabel)
      }

renderDraughtingPreDefinedTextFont :: Span.RenderedStrings -> WipDraughtingPreDefinedTextFont -> Domain.DraughtingPreDefinedTextFont
renderDraughtingPreDefinedTextFont strings (WipDraughtingPreDefinedTextFont field_name) =
  Domain.DraughtingPreDefinedTextFont (renderLabel strings field_name)

data WipDraughtingSpecificationReference
  = WipDraughtingSpecificationReference
      { assignedDocument :: !(M.Ref (Domain.Document))
      , source :: !(WipLabel)
      , specifiedItems :: !(S.SmallArray (Domain.SpecifiedItem))
      }

renderDraughtingSpecificationReference :: Span.RenderedStrings -> WipDraughtingSpecificationReference -> Domain.DraughtingSpecificationReference
renderDraughtingSpecificationReference strings (WipDraughtingSpecificationReference field_assignedDocument field_source field_specifiedItems) =
  Domain.DraughtingSpecificationReference (field_assignedDocument) (renderLabel strings field_source) (field_specifiedItems)

data WipDraughtingSubfigureRepresentation
  = WipDraughtingSubfigureRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDraughtingSubfigureRepresentation :: Span.RenderedStrings -> WipDraughtingSubfigureRepresentation -> Domain.DraughtingSubfigureRepresentation
renderDraughtingSubfigureRepresentation strings (WipDraughtingSubfigureRepresentation field_name field_items field_contextOfItems) =
  Domain.DraughtingSubfigureRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDraughtingSymbolRepresentation
  = WipDraughtingSymbolRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDraughtingSymbolRepresentation :: Span.RenderedStrings -> WipDraughtingSymbolRepresentation -> Domain.DraughtingSymbolRepresentation
renderDraughtingSymbolRepresentation strings (WipDraughtingSymbolRepresentation field_name field_items field_contextOfItems) =
  Domain.DraughtingSymbolRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDraughtingTextLiteralWithDelineation
  = WipDraughtingTextLiteralWithDelineation
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , delineation :: !(WipTextDelineation)
      }

renderDraughtingTextLiteralWithDelineation :: Span.RenderedStrings -> WipDraughtingTextLiteralWithDelineation -> Domain.DraughtingTextLiteralWithDelineation
renderDraughtingTextLiteralWithDelineation strings (WipDraughtingTextLiteralWithDelineation field_name field_literal field_placement field_alignment field_path field_font field_delineation) =
  Domain.DraughtingTextLiteralWithDelineation (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (renderTextDelineation strings field_delineation)

data WipDraughtingTitle
  = WipDraughtingTitle
      { items :: !(S.SmallArray (Domain.DraughtingTitledItem))
      , language :: !(WipLabel)
      , contents :: !(WipText)
      }

renderDraughtingTitle :: Span.RenderedStrings -> WipDraughtingTitle -> Domain.DraughtingTitle
renderDraughtingTitle strings (WipDraughtingTitle field_items field_language field_contents) =
  Domain.DraughtingTitle (field_items) (renderLabel strings field_language) (renderText strings field_contents)

data WipDrawingDefinition
  = WipDrawingDefinition
      { drawingNumber :: !(WipIdentifier)
      , drawingType :: !(P.Maybe (WipLabel))
      }

renderDrawingDefinition :: Span.RenderedStrings -> WipDrawingDefinition -> Domain.DrawingDefinition
renderDrawingDefinition strings (WipDrawingDefinition field_drawingNumber field_drawingType) =
  Domain.DrawingDefinition (renderIdentifier strings field_drawingNumber) (case field_drawingType of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

data WipDrawingRevision
  = WipDrawingRevision
      { revisionIdentifier :: !(WipIdentifier)
      , drawingIdentifier :: !(M.Ref (Domain.DrawingDefinition))
      , intendedScale :: !(P.Maybe (WipText))
      }

renderDrawingRevision :: Span.RenderedStrings -> WipDrawingRevision -> Domain.DrawingRevision
renderDrawingRevision strings (WipDrawingRevision field_revisionIdentifier field_drawingIdentifier field_intendedScale) =
  Domain.DrawingRevision (renderIdentifier strings field_revisionIdentifier) (field_drawingIdentifier) (case field_intendedScale of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipDrawingRevisionSequence = Domain.DrawingRevisionSequence
renderDrawingRevisionSequence :: Span.RenderedStrings -> WipDrawingRevisionSequence -> Domain.DrawingRevisionSequence
renderDrawingRevisionSequence _ value = value

data WipDrawingSheetLayout
  = WipDrawingSheetLayout
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderDrawingSheetLayout :: Span.RenderedStrings -> WipDrawingSheetLayout -> Domain.DrawingSheetLayout
renderDrawingSheetLayout strings (WipDrawingSheetLayout field_name field_items field_contextOfItems) =
  Domain.DrawingSheetLayout (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipDrawingSheetRevision
  = WipDrawingSheetRevision
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      , revisionIdentifier :: !(WipIdentifier)
      }

renderDrawingSheetRevision :: Span.RenderedStrings -> WipDrawingSheetRevision -> Domain.DrawingSheetRevision
renderDrawingSheetRevision strings (WipDrawingSheetRevision field_name field_items field_contextOfItems field_revisionIdentifier) =
  Domain.DrawingSheetRevision (renderLabel strings field_name) (field_items) (field_contextOfItems) (renderIdentifier strings field_revisionIdentifier)

data WipDrawingSheetRevisionUsage
  = WipDrawingSheetRevisionUsage
      { area :: !(M.Ref (Domain.PresentationArea))
      , inSet :: !(M.Ref (Domain.PresentationSet))
      , sheetNumber :: !(WipIdentifier)
      }

renderDrawingSheetRevisionUsage :: Span.RenderedStrings -> WipDrawingSheetRevisionUsage -> Domain.DrawingSheetRevisionUsage
renderDrawingSheetRevisionUsage strings (WipDrawingSheetRevisionUsage field_area field_inSet field_sheetNumber) =
  Domain.DrawingSheetRevisionUsage (field_area) (field_inSet) (renderIdentifier strings field_sheetNumber)

data WipEdge
  = WipEdge
      { name :: !(WipLabel)
      , edgeStart :: !(M.Ref (Domain.Vertex))
      , edgeEnd :: !(M.Ref (Domain.Vertex))
      }

renderEdge :: Span.RenderedStrings -> WipEdge -> Domain.Edge
renderEdge strings (WipEdge field_name field_edgeStart field_edgeEnd) =
  Domain.Edge (renderLabel strings field_name) (field_edgeStart) (field_edgeEnd)

data WipEdgeBasedWireframeModel
  = WipEdgeBasedWireframeModel
      { name :: !(WipLabel)
      , ebwmBoundary :: !(A.PrimArray (M.Ref (Domain.ConnectedEdgeSet)))
      }

renderEdgeBasedWireframeModel :: Span.RenderedStrings -> WipEdgeBasedWireframeModel -> Domain.EdgeBasedWireframeModel
renderEdgeBasedWireframeModel strings (WipEdgeBasedWireframeModel field_name field_ebwmBoundary) =
  Domain.EdgeBasedWireframeModel (renderLabel strings field_name) (field_ebwmBoundary)

data WipEdgeBasedWireframeShapeRepresentation
  = WipEdgeBasedWireframeShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderEdgeBasedWireframeShapeRepresentation :: Span.RenderedStrings -> WipEdgeBasedWireframeShapeRepresentation -> Domain.EdgeBasedWireframeShapeRepresentation
renderEdgeBasedWireframeShapeRepresentation strings (WipEdgeBasedWireframeShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.EdgeBasedWireframeShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipEdgeCurve
  = WipEdgeCurve
      { name :: !(WipLabel)
      , edgeStart :: !(M.Ref (Domain.Vertex))
      , edgeEnd :: !(M.Ref (Domain.Vertex))
      , edgeGeometry :: !(M.Ref (Domain.Curve))
      , sameSense :: !(P.Bool)
      }

renderEdgeCurve :: Span.RenderedStrings -> WipEdgeCurve -> Domain.EdgeCurve
renderEdgeCurve strings (WipEdgeCurve field_name field_edgeStart field_edgeEnd field_edgeGeometry field_sameSense) =
  Domain.EdgeCurve (renderLabel strings field_name) (field_edgeStart) (field_edgeEnd) (field_edgeGeometry) (field_sameSense)

data WipEdgeLoop
  = WipEdgeLoop
      { name :: !(WipLabel)
      , edgeList :: !(A.PrimArray (M.Ref (Domain.OrientedEdge)))
      }

renderEdgeLoop :: Span.RenderedStrings -> WipEdgeLoop -> Domain.EdgeLoop
renderEdgeLoop strings (WipEdgeLoop field_name field_edgeList) =
  Domain.EdgeLoop (renderLabel strings field_name) (field_edgeList)

data WipEdgeRound
  = WipEdgeRound
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderEdgeRound :: Span.RenderedStrings -> WipEdgeRound -> Domain.EdgeRound
renderEdgeRound strings (WipEdgeRound field_name field_description field_ofShape field_productDefinitional) =
  Domain.EdgeRound (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipEffectivity
  = WipEffectivity
      { id :: !(WipIdentifier)
      }

renderEffectivity :: Span.RenderedStrings -> WipEffectivity -> Domain.Effectivity
renderEffectivity strings (WipEffectivity field_id) =
  Domain.Effectivity (renderIdentifier strings field_id)

type WipEffectivityAssignment = Domain.EffectivityAssignment
renderEffectivityAssignment :: Span.RenderedStrings -> WipEffectivityAssignment -> Domain.EffectivityAssignment
renderEffectivityAssignment _ value = value

type WipEffectivityContextAssignment = Domain.EffectivityContextAssignment
renderEffectivityContextAssignment :: Span.RenderedStrings -> WipEffectivityContextAssignment -> Domain.EffectivityContextAssignment
renderEffectivityContextAssignment _ value = value

data WipEffectivityContextRole
  = WipEffectivityContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderEffectivityContextRole :: Span.RenderedStrings -> WipEffectivityContextRole -> Domain.EffectivityContextRole
renderEffectivityContextRole strings (WipEffectivityContextRole field_name field_description) =
  Domain.EffectivityContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipEffectivityRelationship
  = WipEffectivityRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatedEffectivity :: !(M.Ref (Domain.Effectivity))
      , relatingEffectivity :: !(M.Ref (Domain.Effectivity))
      }

renderEffectivityRelationship :: Span.RenderedStrings -> WipEffectivityRelationship -> Domain.EffectivityRelationship
renderEffectivityRelationship strings (WipEffectivityRelationship field_name field_description field_relatedEffectivity field_relatingEffectivity) =
  Domain.EffectivityRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatedEffectivity) (field_relatingEffectivity)

data WipElectricCurrentMeasureWithUnit
  = WipElectricCurrentMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderElectricCurrentMeasureWithUnit :: Span.RenderedStrings -> WipElectricCurrentMeasureWithUnit -> Domain.ElectricCurrentMeasureWithUnit
renderElectricCurrentMeasureWithUnit strings (WipElectricCurrentMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.ElectricCurrentMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipElectricCurrentUnit = Domain.ElectricCurrentUnit
renderElectricCurrentUnit :: Span.RenderedStrings -> WipElectricCurrentUnit -> Domain.ElectricCurrentUnit
renderElectricCurrentUnit _ value = value

data WipElementDelivery
  = WipElementDelivery
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderElementDelivery :: Span.RenderedStrings -> WipElementDelivery -> Domain.ElementDelivery
renderElementDelivery strings (WipElementDelivery field_name field_description field_chosenMethod) =
  Domain.ElementDelivery (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

data WipElementarySurface
  = WipElementarySurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      }

renderElementarySurface :: Span.RenderedStrings -> WipElementarySurface -> Domain.ElementarySurface
renderElementarySurface strings (WipElementarySurface field_name field_position) =
  Domain.ElementarySurface (renderLabel strings field_name) (field_position)

data WipEllipse
  = WipEllipse
      { name :: !(WipLabel)
      , position :: !(Domain.Axis2Placement)
      , semiAxis1 :: !(Domain.PositiveLengthMeasure)
      , semiAxis2 :: !(Domain.PositiveLengthMeasure)
      }

renderEllipse :: Span.RenderedStrings -> WipEllipse -> Domain.Ellipse
renderEllipse strings (WipEllipse field_name field_position field_semiAxis1 field_semiAxis2) =
  Domain.Ellipse (renderLabel strings field_name) (field_position) (field_semiAxis1) (field_semiAxis2)

type WipEnvironment = Domain.Environment
renderEnvironment :: Span.RenderedStrings -> WipEnvironment -> Domain.Environment
renderEnvironment _ value = value

type WipEqualsExpression = Domain.EqualsExpression
renderEqualsExpression :: Span.RenderedStrings -> WipEqualsExpression -> Domain.EqualsExpression
renderEqualsExpression _ value = value

data WipEvaluatedDegeneratePcurve
  = WipEvaluatedDegeneratePcurve
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , referenceToCurve :: !(M.Ref (Domain.DefinitionalRepresentation))
      , equivalentPoint :: !(M.Ref (Domain.CartesianPoint))
      }

renderEvaluatedDegeneratePcurve :: Span.RenderedStrings -> WipEvaluatedDegeneratePcurve -> Domain.EvaluatedDegeneratePcurve
renderEvaluatedDegeneratePcurve strings (WipEvaluatedDegeneratePcurve field_name field_basisSurface field_referenceToCurve field_equivalentPoint) =
  Domain.EvaluatedDegeneratePcurve (renderLabel strings field_name) (field_basisSurface) (field_referenceToCurve) (field_equivalentPoint)

data WipEventOccurrence
  = WipEventOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderEventOccurrence :: Span.RenderedStrings -> WipEventOccurrence -> Domain.EventOccurrence
renderEventOccurrence strings (WipEventOccurrence field_id field_name field_description) =
  Domain.EventOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipEventOccurrenceAssignment = Domain.EventOccurrenceAssignment
renderEventOccurrenceAssignment :: Span.RenderedStrings -> WipEventOccurrenceAssignment -> Domain.EventOccurrenceAssignment
renderEventOccurrenceAssignment _ value = value

type WipEventOccurrenceContextAssignment = Domain.EventOccurrenceContextAssignment
renderEventOccurrenceContextAssignment :: Span.RenderedStrings -> WipEventOccurrenceContextAssignment -> Domain.EventOccurrenceContextAssignment
renderEventOccurrenceContextAssignment _ value = value

data WipEventOccurrenceContextRole
  = WipEventOccurrenceContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderEventOccurrenceContextRole :: Span.RenderedStrings -> WipEventOccurrenceContextRole -> Domain.EventOccurrenceContextRole
renderEventOccurrenceContextRole strings (WipEventOccurrenceContextRole field_name field_description) =
  Domain.EventOccurrenceContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipEventOccurrenceRole
  = WipEventOccurrenceRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderEventOccurrenceRole :: Span.RenderedStrings -> WipEventOccurrenceRole -> Domain.EventOccurrenceRole
renderEventOccurrenceRole strings (WipEventOccurrenceRole field_name field_description) =
  Domain.EventOccurrenceRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipExclusiveProductConceptFeatureCategory
  = WipExclusiveProductConceptFeatureCategory
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderExclusiveProductConceptFeatureCategory :: Span.RenderedStrings -> WipExclusiveProductConceptFeatureCategory -> Domain.ExclusiveProductConceptFeatureCategory
renderExclusiveProductConceptFeatureCategory strings (WipExclusiveProductConceptFeatureCategory field_name field_description) =
  Domain.ExclusiveProductConceptFeatureCategory (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipExecutedAction
  = WipExecutedAction
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderExecutedAction :: Span.RenderedStrings -> WipExecutedAction -> Domain.ExecutedAction
renderExecutedAction strings (WipExecutedAction field_name field_description field_chosenMethod) =
  Domain.ExecutedAction (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

type WipExpFunction = Domain.ExpFunction
renderExpFunction :: Span.RenderedStrings -> WipExpFunction -> Domain.ExpFunction
renderExpFunction _ value = value

type WipExpression = Domain.Expression
renderExpression :: Span.RenderedStrings -> WipExpression -> Domain.Expression
renderExpression _ value = value

data WipExpressionConversionBasedUnit
  = WipExpressionConversionBasedUnit
      { dimensions :: !(M.Ref (Domain.DimensionalExponents))
      , name :: !(WipLabel)
      }

renderExpressionConversionBasedUnit :: Span.RenderedStrings -> WipExpressionConversionBasedUnit -> Domain.ExpressionConversionBasedUnit
renderExpressionConversionBasedUnit strings (WipExpressionConversionBasedUnit field_dimensions field_name) =
  Domain.ExpressionConversionBasedUnit (field_dimensions) (renderLabel strings field_name)

data WipExtension
  = WipExtension
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderExtension :: Span.RenderedStrings -> WipExtension -> Domain.Extension
renderExtension strings (WipExtension field_name field_description field_ofShape field_productDefinitional) =
  Domain.Extension (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipExternalIdentificationAssignment
  = WipExternalIdentificationAssignment
      { assignedId :: !(WipIdentifier)
      , role_ :: !(M.Ref (Domain.IdentificationRole))
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternalIdentificationAssignment :: Span.RenderedStrings -> WipExternalIdentificationAssignment -> Domain.ExternalIdentificationAssignment
renderExternalIdentificationAssignment strings (WipExternalIdentificationAssignment field_assignedId field_role_ field_source) =
  Domain.ExternalIdentificationAssignment (renderIdentifier strings field_assignedId) (field_role_) (field_source)

data WipExternalSource
  = WipExternalSource
      { sourceId :: !(WipSourceItem)
      }

renderExternalSource :: Span.RenderedStrings -> WipExternalSource -> Domain.ExternalSource
renderExternalSource strings (WipExternalSource field_sourceId) =
  Domain.ExternalSource (renderSourceItem strings field_sourceId)

data WipExternallyDefinedCharacterGlyph
  = WipExternallyDefinedCharacterGlyph
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedCharacterGlyph :: Span.RenderedStrings -> WipExternallyDefinedCharacterGlyph -> Domain.ExternallyDefinedCharacterGlyph
renderExternallyDefinedCharacterGlyph strings (WipExternallyDefinedCharacterGlyph field_itemId field_source) =
  Domain.ExternallyDefinedCharacterGlyph (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedClass
  = WipExternallyDefinedClass
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedClass :: Span.RenderedStrings -> WipExternallyDefinedClass -> Domain.ExternallyDefinedClass
renderExternallyDefinedClass strings (WipExternallyDefinedClass field_name field_description field_itemId field_source) =
  Domain.ExternallyDefinedClass (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedCurveFont
  = WipExternallyDefinedCurveFont
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedCurveFont :: Span.RenderedStrings -> WipExternallyDefinedCurveFont -> Domain.ExternallyDefinedCurveFont
renderExternallyDefinedCurveFont strings (WipExternallyDefinedCurveFont field_itemId field_source) =
  Domain.ExternallyDefinedCurveFont (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedDimensionDefinition
  = WipExternallyDefinedDimensionDefinition
      { appliesTo :: !(M.Ref (Domain.ShapeAspect))
      , name :: !(WipLabel)
      , itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedDimensionDefinition :: Span.RenderedStrings -> WipExternallyDefinedDimensionDefinition -> Domain.ExternallyDefinedDimensionDefinition
renderExternallyDefinedDimensionDefinition strings (WipExternallyDefinedDimensionDefinition field_appliesTo field_name field_itemId field_source) =
  Domain.ExternallyDefinedDimensionDefinition (field_appliesTo) (renderLabel strings field_name) (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedFeatureDefinition
  = WipExternallyDefinedFeatureDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedFeatureDefinition :: Span.RenderedStrings -> WipExternallyDefinedFeatureDefinition -> Domain.ExternallyDefinedFeatureDefinition
renderExternallyDefinedFeatureDefinition strings (WipExternallyDefinedFeatureDefinition field_name field_description field_itemId field_source) =
  Domain.ExternallyDefinedFeatureDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedGeneralProperty
  = WipExternallyDefinedGeneralProperty
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedGeneralProperty :: Span.RenderedStrings -> WipExternallyDefinedGeneralProperty -> Domain.ExternallyDefinedGeneralProperty
renderExternallyDefinedGeneralProperty strings (WipExternallyDefinedGeneralProperty field_id field_name field_description field_itemId field_source) =
  Domain.ExternallyDefinedGeneralProperty (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedHatchStyle
  = WipExternallyDefinedHatchStyle
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      , name :: !(WipLabel)
      }

renderExternallyDefinedHatchStyle :: Span.RenderedStrings -> WipExternallyDefinedHatchStyle -> Domain.ExternallyDefinedHatchStyle
renderExternallyDefinedHatchStyle strings (WipExternallyDefinedHatchStyle field_itemId field_source field_name) =
  Domain.ExternallyDefinedHatchStyle (renderSourceItem strings field_itemId) (field_source) (renderLabel strings field_name)

data WipExternallyDefinedItem
  = WipExternallyDefinedItem
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedItem :: Span.RenderedStrings -> WipExternallyDefinedItem -> Domain.ExternallyDefinedItem
renderExternallyDefinedItem strings (WipExternallyDefinedItem field_itemId field_source) =
  Domain.ExternallyDefinedItem (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedItemRelationship
  = WipExternallyDefinedItemRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingItem :: !(M.Ref (Domain.ExternallyDefinedItem))
      , relatedItem :: !(M.Ref (Domain.ExternallyDefinedItem))
      }

renderExternallyDefinedItemRelationship :: Span.RenderedStrings -> WipExternallyDefinedItemRelationship -> Domain.ExternallyDefinedItemRelationship
renderExternallyDefinedItemRelationship strings (WipExternallyDefinedItemRelationship field_name field_description field_relatingItem field_relatedItem) =
  Domain.ExternallyDefinedItemRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingItem) (field_relatedItem)

data WipExternallyDefinedStyle
  = WipExternallyDefinedStyle
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedStyle :: Span.RenderedStrings -> WipExternallyDefinedStyle -> Domain.ExternallyDefinedStyle
renderExternallyDefinedStyle strings (WipExternallyDefinedStyle field_itemId field_source) =
  Domain.ExternallyDefinedStyle (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedSymbol
  = WipExternallyDefinedSymbol
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedSymbol :: Span.RenderedStrings -> WipExternallyDefinedSymbol -> Domain.ExternallyDefinedSymbol
renderExternallyDefinedSymbol strings (WipExternallyDefinedSymbol field_itemId field_source) =
  Domain.ExternallyDefinedSymbol (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedTextFont
  = WipExternallyDefinedTextFont
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderExternallyDefinedTextFont :: Span.RenderedStrings -> WipExternallyDefinedTextFont -> Domain.ExternallyDefinedTextFont
renderExternallyDefinedTextFont strings (WipExternallyDefinedTextFont field_itemId field_source) =
  Domain.ExternallyDefinedTextFont (renderSourceItem strings field_itemId) (field_source)

data WipExternallyDefinedTileStyle
  = WipExternallyDefinedTileStyle
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      , name :: !(WipLabel)
      }

renderExternallyDefinedTileStyle :: Span.RenderedStrings -> WipExternallyDefinedTileStyle -> Domain.ExternallyDefinedTileStyle
renderExternallyDefinedTileStyle strings (WipExternallyDefinedTileStyle field_itemId field_source field_name) =
  Domain.ExternallyDefinedTileStyle (renderSourceItem strings field_itemId) (field_source) (renderLabel strings field_name)

data WipExtrudedAreaSolid
  = WipExtrudedAreaSolid
      { name :: !(WipLabel)
      , sweptArea :: !(M.Ref (Domain.CurveBoundedSurface))
      , extrudedDirection :: !(M.Ref (Domain.Direction))
      , depth :: !(Domain.PositiveLengthMeasure)
      }

renderExtrudedAreaSolid :: Span.RenderedStrings -> WipExtrudedAreaSolid -> Domain.ExtrudedAreaSolid
renderExtrudedAreaSolid strings (WipExtrudedAreaSolid field_name field_sweptArea field_extrudedDirection field_depth) =
  Domain.ExtrudedAreaSolid (renderLabel strings field_name) (field_sweptArea) (field_extrudedDirection) (field_depth)

data WipExtrudedFaceSolid
  = WipExtrudedFaceSolid
      { name :: !(WipLabel)
      , sweptFace :: !(M.Ref (Domain.FaceSurface))
      , extrudedDirection :: !(M.Ref (Domain.Direction))
      , depth :: !(Domain.PositiveLengthMeasure)
      }

renderExtrudedFaceSolid :: Span.RenderedStrings -> WipExtrudedFaceSolid -> Domain.ExtrudedFaceSolid
renderExtrudedFaceSolid strings (WipExtrudedFaceSolid field_name field_sweptFace field_extrudedDirection field_depth) =
  Domain.ExtrudedFaceSolid (renderLabel strings field_name) (field_sweptFace) (field_extrudedDirection) (field_depth)

data WipFace
  = WipFace
      { name :: !(WipLabel)
      , bounds :: !(A.PrimArray (M.Ref (Domain.FaceBound)))
      }

renderFace :: Span.RenderedStrings -> WipFace -> Domain.Face
renderFace strings (WipFace field_name field_bounds) =
  Domain.Face (renderLabel strings field_name) (field_bounds)

data WipFaceBasedSurfaceModel
  = WipFaceBasedSurfaceModel
      { name :: !(WipLabel)
      , fbsmFaces :: !(A.PrimArray (M.Ref (Domain.ConnectedFaceSet)))
      }

renderFaceBasedSurfaceModel :: Span.RenderedStrings -> WipFaceBasedSurfaceModel -> Domain.FaceBasedSurfaceModel
renderFaceBasedSurfaceModel strings (WipFaceBasedSurfaceModel field_name field_fbsmFaces) =
  Domain.FaceBasedSurfaceModel (renderLabel strings field_name) (field_fbsmFaces)

data WipFaceBound
  = WipFaceBound
      { name :: !(WipLabel)
      , bound :: !(M.Ref (Domain.Loop))
      , orientation :: !(P.Bool)
      }

renderFaceBound :: Span.RenderedStrings -> WipFaceBound -> Domain.FaceBound
renderFaceBound strings (WipFaceBound field_name field_bound field_orientation) =
  Domain.FaceBound (renderLabel strings field_name) (field_bound) (field_orientation)

data WipFaceOuterBound
  = WipFaceOuterBound
      { name :: !(WipLabel)
      , bound :: !(M.Ref (Domain.Loop))
      , orientation :: !(P.Bool)
      }

renderFaceOuterBound :: Span.RenderedStrings -> WipFaceOuterBound -> Domain.FaceOuterBound
renderFaceOuterBound strings (WipFaceOuterBound field_name field_bound field_orientation) =
  Domain.FaceOuterBound (renderLabel strings field_name) (field_bound) (field_orientation)

data WipFaceShapeRepresentation
  = WipFaceShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderFaceShapeRepresentation :: Span.RenderedStrings -> WipFaceShapeRepresentation -> Domain.FaceShapeRepresentation
renderFaceShapeRepresentation strings (WipFaceShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.FaceShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipFaceSurface
  = WipFaceSurface
      { name :: !(WipLabel)
      , bounds :: !(A.PrimArray (M.Ref (Domain.FaceBound)))
      , faceGeometry :: !(M.Ref (Domain.Surface))
      , sameSense :: !(P.Bool)
      }

renderFaceSurface :: Span.RenderedStrings -> WipFaceSurface -> Domain.FaceSurface
renderFaceSurface strings (WipFaceSurface field_name field_bounds field_faceGeometry field_sameSense) =
  Domain.FaceSurface (renderLabel strings field_name) (field_bounds) (field_faceGeometry) (field_sameSense)

data WipFacetedBrep
  = WipFacetedBrep
      { name :: !(WipLabel)
      , outer :: !(M.Ref (Domain.ClosedShell))
      }

renderFacetedBrep :: Span.RenderedStrings -> WipFacetedBrep -> Domain.FacetedBrep
renderFacetedBrep strings (WipFacetedBrep field_name field_outer) =
  Domain.FacetedBrep (renderLabel strings field_name) (field_outer)

data WipFacetedBrepShapeRepresentation
  = WipFacetedBrepShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderFacetedBrepShapeRepresentation :: Span.RenderedStrings -> WipFacetedBrepShapeRepresentation -> Domain.FacetedBrepShapeRepresentation
renderFacetedBrepShapeRepresentation strings (WipFacetedBrepShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.FacetedBrepShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipFeatureComponentDefinition
  = WipFeatureComponentDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFeatureComponentDefinition :: Span.RenderedStrings -> WipFeatureComponentDefinition -> Domain.FeatureComponentDefinition
renderFeatureComponentDefinition strings (WipFeatureComponentDefinition field_name field_description) =
  Domain.FeatureComponentDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFeatureComponentRelationship
  = WipFeatureComponentRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderFeatureComponentRelationship :: Span.RenderedStrings -> WipFeatureComponentRelationship -> Domain.FeatureComponentRelationship
renderFeatureComponentRelationship strings (WipFeatureComponentRelationship field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.FeatureComponentRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipFeatureDefinition
  = WipFeatureDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFeatureDefinition :: Span.RenderedStrings -> WipFeatureDefinition -> Domain.FeatureDefinition
renderFeatureDefinition strings (WipFeatureDefinition field_name field_description) =
  Domain.FeatureDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFeatureInPanel
  = WipFeatureInPanel
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFeatureInPanel :: Span.RenderedStrings -> WipFeatureInPanel -> Domain.FeatureInPanel
renderFeatureInPanel strings (WipFeatureInPanel field_name field_description) =
  Domain.FeatureInPanel (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFeaturePattern
  = WipFeaturePattern
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFeaturePattern :: Span.RenderedStrings -> WipFeaturePattern -> Domain.FeaturePattern
renderFeaturePattern strings (WipFeaturePattern field_name field_description) =
  Domain.FeaturePattern (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFeaturedShape
  = WipFeaturedShape
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      }

renderFeaturedShape :: Span.RenderedStrings -> WipFeaturedShape -> Domain.FeaturedShape
renderFeaturedShape strings (WipFeaturedShape field_name field_description field_definition) =
  Domain.FeaturedShape (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition)

data WipFillAreaStyle
  = WipFillAreaStyle
      { name :: !(WipLabel)
      , fillStyles :: !(S.SmallArray (Domain.FillStyleSelect))
      }

renderFillAreaStyle :: Span.RenderedStrings -> WipFillAreaStyle -> Domain.FillAreaStyle
renderFillAreaStyle strings (WipFillAreaStyle field_name field_fillStyles) =
  Domain.FillAreaStyle (renderLabel strings field_name) (field_fillStyles)

data WipFillAreaStyleColour
  = WipFillAreaStyleColour
      { name :: !(WipLabel)
      , fillColour :: !(M.Ref (Domain.Colour))
      }

renderFillAreaStyleColour :: Span.RenderedStrings -> WipFillAreaStyleColour -> Domain.FillAreaStyleColour
renderFillAreaStyleColour strings (WipFillAreaStyleColour field_name field_fillColour) =
  Domain.FillAreaStyleColour (renderLabel strings field_name) (field_fillColour)

data WipFillAreaStyleHatching
  = WipFillAreaStyleHatching
      { name :: !(WipLabel)
      , hatchLineAppearance :: !(M.Ref (Domain.CurveStyle))
      , startOfNextHatchLine :: !(M.Ref (Domain.OneDirectionRepeatFactor))
      , pointOfReferenceHatchLine :: !(M.Ref (Domain.CartesianPoint))
      , patternStart :: !(M.Ref (Domain.CartesianPoint))
      , hatchLineAngle :: !(Domain.PlaneAngleMeasure)
      }

renderFillAreaStyleHatching :: Span.RenderedStrings -> WipFillAreaStyleHatching -> Domain.FillAreaStyleHatching
renderFillAreaStyleHatching strings (WipFillAreaStyleHatching field_name field_hatchLineAppearance field_startOfNextHatchLine field_pointOfReferenceHatchLine field_patternStart field_hatchLineAngle) =
  Domain.FillAreaStyleHatching (renderLabel strings field_name) (field_hatchLineAppearance) (field_startOfNextHatchLine) (field_pointOfReferenceHatchLine) (field_patternStart) (field_hatchLineAngle)

data WipFillAreaStyleTileSymbolWithStyle
  = WipFillAreaStyleTileSymbolWithStyle
      { name :: !(WipLabel)
      , symbol :: !(M.Ref (Domain.AnnotationSymbolOccurrence))
      }

renderFillAreaStyleTileSymbolWithStyle :: Span.RenderedStrings -> WipFillAreaStyleTileSymbolWithStyle -> Domain.FillAreaStyleTileSymbolWithStyle
renderFillAreaStyleTileSymbolWithStyle strings (WipFillAreaStyleTileSymbolWithStyle field_name field_symbol) =
  Domain.FillAreaStyleTileSymbolWithStyle (renderLabel strings field_name) (field_symbol)

data WipFillAreaStyleTiles
  = WipFillAreaStyleTiles
      { name :: !(WipLabel)
      , tilingPattern :: !(M.Ref (Domain.TwoDirectionRepeatFactor))
      , tiles :: !(S.SmallArray (Domain.FillAreaStyleTileShapeSelect))
      , tilingScale :: !(Domain.PositiveRatioMeasure)
      }

renderFillAreaStyleTiles :: Span.RenderedStrings -> WipFillAreaStyleTiles -> Domain.FillAreaStyleTiles
renderFillAreaStyleTiles strings (WipFillAreaStyleTiles field_name field_tilingPattern field_tiles field_tilingScale) =
  Domain.FillAreaStyleTiles (renderLabel strings field_name) (field_tilingPattern) (field_tiles) (field_tilingScale)

data WipFillet
  = WipFillet
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderFillet :: Span.RenderedStrings -> WipFillet -> Domain.Fillet
renderFillet strings (WipFillet field_name field_description field_ofShape field_productDefinitional) =
  Domain.Fillet (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipFlatnessTolerance
  = WipFlatnessTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderFlatnessTolerance :: Span.RenderedStrings -> WipFlatnessTolerance -> Domain.FlatnessTolerance
renderFlatnessTolerance strings (WipFlatnessTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.FlatnessTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

type WipFormatFunction = Domain.FormatFunction
renderFormatFunction :: Span.RenderedStrings -> WipFormatFunction -> Domain.FormatFunction
renderFormatFunction _ value = value

type WipFoundedItem = Domain.FoundedItem
renderFoundedItem :: Span.RenderedStrings -> WipFoundedItem -> Domain.FoundedItem
renderFoundedItem _ value = value

data WipFoundedKinematicPath
  = WipFoundedKinematicPath
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.KinematicPath)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderFoundedKinematicPath :: Span.RenderedStrings -> WipFoundedKinematicPath -> Domain.FoundedKinematicPath
renderFoundedKinematicPath strings (WipFoundedKinematicPath field_name field_items field_contextOfItems) =
  Domain.FoundedKinematicPath (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipFullyConstrainedPair
  = WipFullyConstrainedPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderFullyConstrainedPair :: Span.RenderedStrings -> WipFullyConstrainedPair -> Domain.FullyConstrainedPair
renderFullyConstrainedPair strings (WipFullyConstrainedPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.FullyConstrainedPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

data WipFunctionallyDefinedTransformation
  = WipFunctionallyDefinedTransformation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFunctionallyDefinedTransformation :: Span.RenderedStrings -> WipFunctionallyDefinedTransformation -> Domain.FunctionallyDefinedTransformation
renderFunctionallyDefinedTransformation strings (WipFunctionallyDefinedTransformation field_name field_description) =
  Domain.FunctionallyDefinedTransformation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipGearPair
  = WipGearPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , radiusFirstLink :: !(Domain.LengthMeasure)
      , radiusSecondLink :: !(Domain.LengthMeasure)
      , bevel :: !(Domain.PlaneAngleMeasure)
      , helicalAngle :: !(Domain.PlaneAngleMeasure)
      , gearRatio :: !(P.Double)
      }

renderGearPair :: Span.RenderedStrings -> WipGearPair -> Domain.GearPair
renderGearPair strings (WipGearPair field_name field_description field_transformItem1 field_transformItem2 field_joint field_radiusFirstLink field_radiusSecondLink field_bevel field_helicalAngle field_gearRatio) =
  Domain.GearPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_radiusFirstLink) (field_radiusSecondLink) (field_bevel) (field_helicalAngle) (field_gearRatio)

type WipGearPairRange = Domain.GearPairRange
renderGearPairRange :: Span.RenderedStrings -> WipGearPairRange -> Domain.GearPairRange
renderGearPairRange _ value = value

type WipGearPairValue = Domain.GearPairValue
renderGearPairValue :: Span.RenderedStrings -> WipGearPairValue -> Domain.GearPairValue
renderGearPairValue _ value = value

data WipGeneralFeature
  = WipGeneralFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderGeneralFeature :: Span.RenderedStrings -> WipGeneralFeature -> Domain.GeneralFeature
renderGeneralFeature strings (WipGeneralFeature field_name field_description) =
  Domain.GeneralFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipGeneralMaterialProperty
  = WipGeneralMaterialProperty
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderGeneralMaterialProperty :: Span.RenderedStrings -> WipGeneralMaterialProperty -> Domain.GeneralMaterialProperty
renderGeneralMaterialProperty strings (WipGeneralMaterialProperty field_id field_name field_description) =
  Domain.GeneralMaterialProperty (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipGeneralProperty
  = WipGeneralProperty
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderGeneralProperty :: Span.RenderedStrings -> WipGeneralProperty -> Domain.GeneralProperty
renderGeneralProperty strings (WipGeneralProperty field_id field_name field_description) =
  Domain.GeneralProperty (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipGeneralPropertyAssociation
  = WipGeneralPropertyAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , baseDefinition :: !(M.Ref (Domain.GeneralProperty))
      , derivedDefinition :: !(Domain.DerivedPropertySelect)
      }

renderGeneralPropertyAssociation :: Span.RenderedStrings -> WipGeneralPropertyAssociation -> Domain.GeneralPropertyAssociation
renderGeneralPropertyAssociation strings (WipGeneralPropertyAssociation field_name field_description field_baseDefinition field_derivedDefinition) =
  Domain.GeneralPropertyAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_baseDefinition) (field_derivedDefinition)

data WipGeneralPropertyRelationship
  = WipGeneralPropertyRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProperty :: !(M.Ref (Domain.GeneralProperty))
      , relatedProperty :: !(M.Ref (Domain.GeneralProperty))
      }

renderGeneralPropertyRelationship :: Span.RenderedStrings -> WipGeneralPropertyRelationship -> Domain.GeneralPropertyRelationship
renderGeneralPropertyRelationship strings (WipGeneralPropertyRelationship field_name field_description field_relatingProperty field_relatedProperty) =
  Domain.GeneralPropertyRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProperty) (field_relatedProperty)

data WipGenericCharacterGlyphSymbol
  = WipGenericCharacterGlyphSymbol
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderGenericCharacterGlyphSymbol :: Span.RenderedStrings -> WipGenericCharacterGlyphSymbol -> Domain.GenericCharacterGlyphSymbol
renderGenericCharacterGlyphSymbol strings (WipGenericCharacterGlyphSymbol field_name field_items field_contextOfItems) =
  Domain.GenericCharacterGlyphSymbol (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipGenericExpression = Domain.GenericExpression
renderGenericExpression :: Span.RenderedStrings -> WipGenericExpression -> Domain.GenericExpression
renderGenericExpression _ value = value

type WipGenericLiteral = Domain.GenericLiteral
renderGenericLiteral :: Span.RenderedStrings -> WipGenericLiteral -> Domain.GenericLiteral
renderGenericLiteral _ value = value

type WipGenericVariable = Domain.GenericVariable
renderGenericVariable :: Span.RenderedStrings -> WipGenericVariable -> Domain.GenericVariable
renderGenericVariable _ value = value

data WipGeometricAlignment
  = WipGeometricAlignment
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderGeometricAlignment :: Span.RenderedStrings -> WipGeometricAlignment -> Domain.GeometricAlignment
renderGeometricAlignment strings (WipGeometricAlignment field_name field_description field_ofShape field_productDefinitional) =
  Domain.GeometricAlignment (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipGeometricCurveSet
  = WipGeometricCurveSet
      { name :: !(WipLabel)
      , elements :: !(S.SmallArray (Domain.GeometricSetSelect))
      }

renderGeometricCurveSet :: Span.RenderedStrings -> WipGeometricCurveSet -> Domain.GeometricCurveSet
renderGeometricCurveSet strings (WipGeometricCurveSet field_name field_elements) =
  Domain.GeometricCurveSet (renderLabel strings field_name) (field_elements)

data WipGeometricIntersection
  = WipGeometricIntersection
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderGeometricIntersection :: Span.RenderedStrings -> WipGeometricIntersection -> Domain.GeometricIntersection
renderGeometricIntersection strings (WipGeometricIntersection field_name field_description field_ofShape field_productDefinitional) =
  Domain.GeometricIntersection (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipGeometricItemSpecificUsage
  = WipGeometricItemSpecificUsage
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(M.Ref (Domain.ShapeAspect))
      , usedRepresentation :: !(M.Ref (Domain.ShapeRepresentation))
      , identifiedItem :: !(M.Ref (Domain.GeometricRepresentationItem))
      }

renderGeometricItemSpecificUsage :: Span.RenderedStrings -> WipGeometricItemSpecificUsage -> Domain.GeometricItemSpecificUsage
renderGeometricItemSpecificUsage strings (WipGeometricItemSpecificUsage field_name field_description field_definition field_usedRepresentation field_identifiedItem) =
  Domain.GeometricItemSpecificUsage (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition) (field_usedRepresentation) (field_identifiedItem)

data WipGeometricRepresentationContext
  = WipGeometricRepresentationContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      , coordinateSpaceDimension :: !(Domain.DimensionCount)
      }

renderGeometricRepresentationContext :: Span.RenderedStrings -> WipGeometricRepresentationContext -> Domain.GeometricRepresentationContext
renderGeometricRepresentationContext strings (WipGeometricRepresentationContext field_contextIdentifier field_contextType field_coordinateSpaceDimension) =
  Domain.GeometricRepresentationContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType) (field_coordinateSpaceDimension)

data WipGeometricRepresentationItem
  = WipGeometricRepresentationItem
      { name :: !(WipLabel)
      }

renderGeometricRepresentationItem :: Span.RenderedStrings -> WipGeometricRepresentationItem -> Domain.GeometricRepresentationItem
renderGeometricRepresentationItem strings (WipGeometricRepresentationItem field_name) =
  Domain.GeometricRepresentationItem (renderLabel strings field_name)

data WipGeometricSet
  = WipGeometricSet
      { name :: !(WipLabel)
      , elements :: !(S.SmallArray (Domain.GeometricSetSelect))
      }

renderGeometricSet :: Span.RenderedStrings -> WipGeometricSet -> Domain.GeometricSet
renderGeometricSet strings (WipGeometricSet field_name field_elements) =
  Domain.GeometricSet (renderLabel strings field_name) (field_elements)

data WipGeometricTolerance
  = WipGeometricTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderGeometricTolerance :: Span.RenderedStrings -> WipGeometricTolerance -> Domain.GeometricTolerance
renderGeometricTolerance strings (WipGeometricTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.GeometricTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

data WipGeometricToleranceRelationship
  = WipGeometricToleranceRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingGeometricTolerance :: !(M.Ref (Domain.GeometricTolerance))
      , relatedGeometricTolerance :: !(M.Ref (Domain.GeometricTolerance))
      }

renderGeometricToleranceRelationship :: Span.RenderedStrings -> WipGeometricToleranceRelationship -> Domain.GeometricToleranceRelationship
renderGeometricToleranceRelationship strings (WipGeometricToleranceRelationship field_name field_description field_relatingGeometricTolerance field_relatedGeometricTolerance) =
  Domain.GeometricToleranceRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingGeometricTolerance) (field_relatedGeometricTolerance)

data WipGeometricToleranceWithDatumReference
  = WipGeometricToleranceWithDatumReference
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderGeometricToleranceWithDatumReference :: Span.RenderedStrings -> WipGeometricToleranceWithDatumReference -> Domain.GeometricToleranceWithDatumReference
renderGeometricToleranceWithDatumReference strings (WipGeometricToleranceWithDatumReference field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.GeometricToleranceWithDatumReference (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipGeometricToleranceWithDefinedUnit
  = WipGeometricToleranceWithDefinedUnit
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , unitSize :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderGeometricToleranceWithDefinedUnit :: Span.RenderedStrings -> WipGeometricToleranceWithDefinedUnit -> Domain.GeometricToleranceWithDefinedUnit
renderGeometricToleranceWithDefinedUnit strings (WipGeometricToleranceWithDefinedUnit field_name field_description field_magnitude field_tolerancedShapeAspect field_unitSize) =
  Domain.GeometricToleranceWithDefinedUnit (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_unitSize)

data WipGeometricalToleranceCallout
  = WipGeometricalToleranceCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderGeometricalToleranceCallout :: Span.RenderedStrings -> WipGeometricalToleranceCallout -> Domain.GeometricalToleranceCallout
renderGeometricalToleranceCallout strings (WipGeometricalToleranceCallout field_name field_contents) =
  Domain.GeometricalToleranceCallout (renderLabel strings field_name) (field_contents)

data WipGeometricallyBounded2DWireframeRepresentation
  = WipGeometricallyBounded2DWireframeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderGeometricallyBounded2DWireframeRepresentation :: Span.RenderedStrings -> WipGeometricallyBounded2DWireframeRepresentation -> Domain.GeometricallyBounded2DWireframeRepresentation
renderGeometricallyBounded2DWireframeRepresentation strings (WipGeometricallyBounded2DWireframeRepresentation field_name field_items field_contextOfItems) =
  Domain.GeometricallyBounded2DWireframeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipGeometricallyBoundedSurfaceShapeRepresentation
  = WipGeometricallyBoundedSurfaceShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderGeometricallyBoundedSurfaceShapeRepresentation :: Span.RenderedStrings -> WipGeometricallyBoundedSurfaceShapeRepresentation -> Domain.GeometricallyBoundedSurfaceShapeRepresentation
renderGeometricallyBoundedSurfaceShapeRepresentation strings (WipGeometricallyBoundedSurfaceShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.GeometricallyBoundedSurfaceShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipGeometricallyBoundedWireframeShapeRepresentation
  = WipGeometricallyBoundedWireframeShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderGeometricallyBoundedWireframeShapeRepresentation :: Span.RenderedStrings -> WipGeometricallyBoundedWireframeShapeRepresentation -> Domain.GeometricallyBoundedWireframeShapeRepresentation
renderGeometricallyBoundedWireframeShapeRepresentation strings (WipGeometricallyBoundedWireframeShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.GeometricallyBoundedWireframeShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipGlobalUncertaintyAssignedContext
  = WipGlobalUncertaintyAssignedContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      , uncertainty :: !(A.PrimArray (M.Ref (Domain.UncertaintyMeasureWithUnit)))
      }

renderGlobalUncertaintyAssignedContext :: Span.RenderedStrings -> WipGlobalUncertaintyAssignedContext -> Domain.GlobalUncertaintyAssignedContext
renderGlobalUncertaintyAssignedContext strings (WipGlobalUncertaintyAssignedContext field_contextIdentifier field_contextType field_uncertainty) =
  Domain.GlobalUncertaintyAssignedContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType) (field_uncertainty)

data WipGlobalUnitAssignedContext
  = WipGlobalUnitAssignedContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      , units :: !(S.SmallArray (Domain.Unit))
      }

renderGlobalUnitAssignedContext :: Span.RenderedStrings -> WipGlobalUnitAssignedContext -> Domain.GlobalUnitAssignedContext
renderGlobalUnitAssignedContext strings (WipGlobalUnitAssignedContext field_contextIdentifier field_contextType field_units) =
  Domain.GlobalUnitAssignedContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType) (field_units)

data WipGroup
  = WipGroup
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderGroup :: Span.RenderedStrings -> WipGroup -> Domain.Group
renderGroup strings (WipGroup field_name field_description) =
  Domain.Group (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipGroupAssignment = Domain.GroupAssignment
renderGroupAssignment :: Span.RenderedStrings -> WipGroupAssignment -> Domain.GroupAssignment
renderGroupAssignment _ value = value

data WipGroupRelationship
  = WipGroupRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingGroup :: !(M.Ref (Domain.Group))
      , relatedGroup :: !(M.Ref (Domain.Group))
      }

renderGroupRelationship :: Span.RenderedStrings -> WipGroupRelationship -> Domain.GroupRelationship
renderGroupRelationship strings (WipGroupRelationship field_name field_description field_relatingGroup field_relatedGroup) =
  Domain.GroupRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingGroup) (field_relatedGroup)

data WipHalfSpaceSolid
  = WipHalfSpaceSolid
      { name :: !(WipLabel)
      , baseSurface :: !(M.Ref (Domain.Surface))
      , agreementFlag :: !(P.Bool)
      }

renderHalfSpaceSolid :: Span.RenderedStrings -> WipHalfSpaceSolid -> Domain.HalfSpaceSolid
renderHalfSpaceSolid strings (WipHalfSpaceSolid field_name field_baseSurface field_agreementFlag) =
  Domain.HalfSpaceSolid (renderLabel strings field_name) (field_baseSurface) (field_agreementFlag)

data WipHardnessRepresentation
  = WipHardnessRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderHardnessRepresentation :: Span.RenderedStrings -> WipHardnessRepresentation -> Domain.HardnessRepresentation
renderHardnessRepresentation strings (WipHardnessRepresentation field_name field_items field_contextOfItems) =
  Domain.HardnessRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipHiddenElementOverRidingStyledItem
  = WipHiddenElementOverRidingStyledItem
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      , overRiddenStyle :: !(M.Ref (Domain.StyledItem))
      , styleContext :: !(S.SmallArray (Domain.StyleContextSelect))
      }

renderHiddenElementOverRidingStyledItem :: Span.RenderedStrings -> WipHiddenElementOverRidingStyledItem -> Domain.HiddenElementOverRidingStyledItem
renderHiddenElementOverRidingStyledItem strings (WipHiddenElementOverRidingStyledItem field_name field_styles field_item field_overRiddenStyle field_styleContext) =
  Domain.HiddenElementOverRidingStyledItem (renderLabel strings field_name) (field_styles) (field_item) (field_overRiddenStyle) (field_styleContext)

data WipHoleBottom
  = WipHoleBottom
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderHoleBottom :: Span.RenderedStrings -> WipHoleBottom -> Domain.HoleBottom
renderHoleBottom strings (WipHoleBottom field_name field_description field_ofShape field_productDefinitional) =
  Domain.HoleBottom (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipHoleInPanel
  = WipHoleInPanel
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderHoleInPanel :: Span.RenderedStrings -> WipHoleInPanel -> Domain.HoleInPanel
renderHoleInPanel strings (WipHoleInPanel field_name field_description) =
  Domain.HoleInPanel (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipHomokineticPair
  = WipHomokineticPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , inputSkewAngle :: !(P.Maybe (Domain.PlaneAngleMeasure))
      }

renderHomokineticPair :: Span.RenderedStrings -> WipHomokineticPair -> Domain.HomokineticPair
renderHomokineticPair strings (WipHomokineticPair field_name field_description field_transformItem1 field_transformItem2 field_joint field_inputSkewAngle) =
  Domain.HomokineticPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_inputSkewAngle)

data WipHyperbola
  = WipHyperbola
      { name :: !(WipLabel)
      , position :: !(Domain.Axis2Placement)
      , semiAxis :: !(Domain.PositiveLengthMeasure)
      , semiImagAxis :: !(Domain.PositiveLengthMeasure)
      }

renderHyperbola :: Span.RenderedStrings -> WipHyperbola -> Domain.Hyperbola
renderHyperbola strings (WipHyperbola field_name field_position field_semiAxis field_semiImagAxis) =
  Domain.Hyperbola (renderLabel strings field_name) (field_position) (field_semiAxis) (field_semiImagAxis)

data WipIdAttribute
  = WipIdAttribute
      { attributeValue :: !(WipIdentifier)
      , identifiedItem :: !(Domain.IdAttributeSelect)
      }

renderIdAttribute :: Span.RenderedStrings -> WipIdAttribute -> Domain.IdAttribute
renderIdAttribute strings (WipIdAttribute field_attributeValue field_identifiedItem) =
  Domain.IdAttribute (renderIdentifier strings field_attributeValue) (field_identifiedItem)

data WipIdentificationAssignment
  = WipIdentificationAssignment
      { assignedId :: !(WipIdentifier)
      , role_ :: !(M.Ref (Domain.IdentificationRole))
      }

renderIdentificationAssignment :: Span.RenderedStrings -> WipIdentificationAssignment -> Domain.IdentificationAssignment
renderIdentificationAssignment strings (WipIdentificationAssignment field_assignedId field_role_) =
  Domain.IdentificationAssignment (renderIdentifier strings field_assignedId) (field_role_)

data WipIdentificationRole
  = WipIdentificationRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderIdentificationRole :: Span.RenderedStrings -> WipIdentificationRole -> Domain.IdentificationRole
renderIdentificationRole strings (WipIdentificationRole field_name field_description) =
  Domain.IdentificationRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipInclusionProductConceptFeature
  = WipInclusionProductConceptFeature
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , condition :: !(M.Ref (Domain.ConceptFeatureRelationshipWithCondition))
      }

renderInclusionProductConceptFeature :: Span.RenderedStrings -> WipInclusionProductConceptFeature -> Domain.InclusionProductConceptFeature
renderInclusionProductConceptFeature strings (WipInclusionProductConceptFeature field_id field_name field_description field_condition) =
  Domain.InclusionProductConceptFeature (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_condition)

type WipIndexExpression = Domain.IndexExpression
renderIndexExpression :: Span.RenderedStrings -> WipIndexExpression -> Domain.IndexExpression
renderIndexExpression _ value = value

type WipInitialState = Domain.InitialState
renderInitialState :: Span.RenderedStrings -> WipInitialState -> Domain.InitialState
renderInitialState _ value = value

data WipInstancedFeature
  = WipInstancedFeature
      { shapeAspectName :: !(WipLabel)
      , shapeAspectDescription :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      }

renderInstancedFeature :: Span.RenderedStrings -> WipInstancedFeature -> Domain.InstancedFeature
renderInstancedFeature strings (WipInstancedFeature field_shapeAspectName field_shapeAspectDescription field_ofShape field_productDefinitional field_characterizedObjectName field_characterizedObjectDescription) =
  Domain.InstancedFeature (renderLabel strings field_shapeAspectName) (case field_shapeAspectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipIntLiteral = Domain.IntLiteral
renderIntLiteral :: Span.RenderedStrings -> WipIntLiteral -> Domain.IntLiteral
renderIntLiteral _ value = value

type WipIntNumericVariable = Domain.IntNumericVariable
renderIntNumericVariable :: Span.RenderedStrings -> WipIntNumericVariable -> Domain.IntNumericVariable
renderIntNumericVariable _ value = value

type WipIntValueFunction = Domain.IntValueFunction
renderIntValueFunction :: Span.RenderedStrings -> WipIntValueFunction -> Domain.IntValueFunction
renderIntValueFunction _ value = value

type WipIntegerDefinedFunction = Domain.IntegerDefinedFunction
renderIntegerDefinedFunction :: Span.RenderedStrings -> WipIntegerDefinedFunction -> Domain.IntegerDefinedFunction
renderIntegerDefinedFunction _ value = value

type WipInterpolatedConfigurationSequence = Domain.InterpolatedConfigurationSequence
renderInterpolatedConfigurationSequence :: Span.RenderedStrings -> WipInterpolatedConfigurationSequence -> Domain.InterpolatedConfigurationSequence
renderInterpolatedConfigurationSequence _ value = value

data WipIntersectionCurve
  = WipIntersectionCurve
      { name :: !(WipLabel)
      , curve3D :: !(M.Ref (Domain.Curve))
      , associatedGeometry :: !(S.SmallArray (Domain.PcurveOrSurface))
      , masterRepresentation :: !(Domain.PreferredSurfaceCurveRepresentation)
      }

renderIntersectionCurve :: Span.RenderedStrings -> WipIntersectionCurve -> Domain.IntersectionCurve
renderIntersectionCurve strings (WipIntersectionCurve field_name field_curve3D field_associatedGeometry field_masterRepresentation) =
  Domain.IntersectionCurve (renderLabel strings field_name) (field_curve3D) (field_associatedGeometry) (field_masterRepresentation)

type WipIntervalExpression = Domain.IntervalExpression
renderIntervalExpression :: Span.RenderedStrings -> WipIntervalExpression -> Domain.IntervalExpression
renderIntervalExpression _ value = value

type WipInvisibility = Domain.Invisibility
renderInvisibility :: Span.RenderedStrings -> WipInvisibility -> Domain.Invisibility
renderInvisibility _ value = value

data WipItemDefinedTransformation
  = WipItemDefinedTransformation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      }

renderItemDefinedTransformation :: Span.RenderedStrings -> WipItemDefinedTransformation -> Domain.ItemDefinedTransformation
renderItemDefinedTransformation strings (WipItemDefinedTransformation field_name field_description field_transformItem1 field_transformItem2) =
  Domain.ItemDefinedTransformation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2)

data WipItemIdentifiedRepresentationUsage
  = WipItemIdentifiedRepresentationUsage
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.RepresentedDefinition)
      , usedRepresentation :: !(M.Ref (Domain.Representation))
      , identifiedItem :: !(M.Ref (Domain.RepresentationItem))
      }

renderItemIdentifiedRepresentationUsage :: Span.RenderedStrings -> WipItemIdentifiedRepresentationUsage -> Domain.ItemIdentifiedRepresentationUsage
renderItemIdentifiedRepresentationUsage strings (WipItemIdentifiedRepresentationUsage field_name field_description field_definition field_usedRepresentation field_identifiedItem) =
  Domain.ItemIdentifiedRepresentationUsage (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition) (field_usedRepresentation) (field_identifiedItem)

data WipJoggle
  = WipJoggle
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderJoggle :: Span.RenderedStrings -> WipJoggle -> Domain.Joggle
renderJoggle strings (WipJoggle field_name field_description) =
  Domain.Joggle (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipJoggleTermination
  = WipJoggleTermination
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderJoggleTermination :: Span.RenderedStrings -> WipJoggleTermination -> Domain.JoggleTermination
renderJoggleTermination strings (WipJoggleTermination field_name field_description field_ofShape field_productDefinitional) =
  Domain.JoggleTermination (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

type WipKinematicAnalysisConsistency = Domain.KinematicAnalysisConsistency
renderKinematicAnalysisConsistency :: Span.RenderedStrings -> WipKinematicAnalysisConsistency -> Domain.KinematicAnalysisConsistency
renderKinematicAnalysisConsistency _ value = value

type WipKinematicAnalysisResult = Domain.KinematicAnalysisResult
renderKinematicAnalysisResult :: Span.RenderedStrings -> WipKinematicAnalysisResult -> Domain.KinematicAnalysisResult
renderKinematicAnalysisResult _ value = value

type WipKinematicControl = Domain.KinematicControl
renderKinematicControl :: Span.RenderedStrings -> WipKinematicControl -> Domain.KinematicControl
renderKinematicControl _ value = value

data WipKinematicFrameBackgroundRepresentation
  = WipKinematicFrameBackgroundRepresentation
      { name :: !(WipLabel)
      , items :: !(S.SmallArray (Domain.KinematicFrameBackground))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderKinematicFrameBackgroundRepresentation :: Span.RenderedStrings -> WipKinematicFrameBackgroundRepresentation -> Domain.KinematicFrameBackgroundRepresentation
renderKinematicFrameBackgroundRepresentation strings (WipKinematicFrameBackgroundRepresentation field_name field_items field_contextOfItems) =
  Domain.KinematicFrameBackgroundRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipKinematicFrameBackgroundRepresentationAssociation
  = WipKinematicFrameBackgroundRepresentationAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(M.Ref (Domain.Representation))
      , transformationOperator :: !(M.Ref (Domain.KinematicFrameBasedTransformation))
      }

renderKinematicFrameBackgroundRepresentationAssociation :: Span.RenderedStrings -> WipKinematicFrameBackgroundRepresentationAssociation -> Domain.KinematicFrameBackgroundRepresentationAssociation
renderKinematicFrameBackgroundRepresentationAssociation strings (WipKinematicFrameBackgroundRepresentationAssociation field_name field_description field_rep1 field_rep2 field_transformationOperator) =
  Domain.KinematicFrameBackgroundRepresentationAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2) (field_transformationOperator)

data WipKinematicFrameBasedTransformation
  = WipKinematicFrameBasedTransformation
      { representationItemName :: !(WipLabel)
      , functionallyDefinedTransformationName :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformator :: !(Domain.RigidPlacement)
      }

renderKinematicFrameBasedTransformation :: Span.RenderedStrings -> WipKinematicFrameBasedTransformation -> Domain.KinematicFrameBasedTransformation
renderKinematicFrameBasedTransformation strings (WipKinematicFrameBasedTransformation field_representationItemName field_functionallyDefinedTransformationName field_description field_transformator) =
  Domain.KinematicFrameBasedTransformation (renderLabel strings field_representationItemName) (renderLabel strings field_functionallyDefinedTransformationName) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformator)

data WipKinematicGroundRepresentation
  = WipKinematicGroundRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderKinematicGroundRepresentation :: Span.RenderedStrings -> WipKinematicGroundRepresentation -> Domain.KinematicGroundRepresentation
renderKinematicGroundRepresentation strings (WipKinematicGroundRepresentation field_name field_items field_contextOfItems) =
  Domain.KinematicGroundRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipKinematicJoint = Domain.KinematicJoint
renderKinematicJoint :: Span.RenderedStrings -> WipKinematicJoint -> Domain.KinematicJoint
renderKinematicJoint _ value = value

type WipKinematicLink = Domain.KinematicLink
renderKinematicLink :: Span.RenderedStrings -> WipKinematicLink -> Domain.KinematicLink
renderKinematicLink _ value = value

data WipKinematicLinkRepresentation
  = WipKinematicLinkRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderKinematicLinkRepresentation :: Span.RenderedStrings -> WipKinematicLinkRepresentation -> Domain.KinematicLinkRepresentation
renderKinematicLinkRepresentation strings (WipKinematicLinkRepresentation field_name field_items field_contextOfItems) =
  Domain.KinematicLinkRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipKinematicLinkRepresentationAssociation
  = WipKinematicLinkRepresentationAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.KinematicLinkRepresentation))
      , rep2 :: !(M.Ref (Domain.Representation))
      }

renderKinematicLinkRepresentationAssociation :: Span.RenderedStrings -> WipKinematicLinkRepresentationAssociation -> Domain.KinematicLinkRepresentationAssociation
renderKinematicLinkRepresentationAssociation strings (WipKinematicLinkRepresentationAssociation field_name field_description field_rep1 field_rep2) =
  Domain.KinematicLinkRepresentationAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2)

type WipKinematicLinkRepresentationRelation = Domain.KinematicLinkRepresentationRelation
renderKinematicLinkRepresentationRelation :: Span.RenderedStrings -> WipKinematicLinkRepresentationRelation -> Domain.KinematicLinkRepresentationRelation
renderKinematicLinkRepresentationRelation _ value = value

data WipKinematicPair
  = WipKinematicPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderKinematicPair :: Span.RenderedStrings -> WipKinematicPair -> Domain.KinematicPair
renderKinematicPair strings (WipKinematicPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.KinematicPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

data WipKinematicPath
  = WipKinematicPath
      { name :: !(WipLabel)
      }

renderKinematicPath :: Span.RenderedStrings -> WipKinematicPath -> Domain.KinematicPath
renderKinematicPath strings (WipKinematicPath field_name) =
  Domain.KinematicPath (renderLabel strings field_name)

data WipKinematicPropertyDefinition
  = WipKinematicPropertyDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      , groundDefinition :: !(Domain.CharacterizedDefinition)
      }

renderKinematicPropertyDefinition :: Span.RenderedStrings -> WipKinematicPropertyDefinition -> Domain.KinematicPropertyDefinition
renderKinematicPropertyDefinition strings (WipKinematicPropertyDefinition field_name field_description field_definition field_groundDefinition) =
  Domain.KinematicPropertyDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition) (field_groundDefinition)

type WipKinematicPropertyRepresentationRelation = Domain.KinematicPropertyRepresentationRelation
renderKinematicPropertyRepresentationRelation :: Span.RenderedStrings -> WipKinematicPropertyRepresentationRelation -> Domain.KinematicPropertyRepresentationRelation
renderKinematicPropertyRepresentationRelation _ value = value

type WipKinematicStructure = Domain.KinematicStructure
renderKinematicStructure :: Span.RenderedStrings -> WipKinematicStructure -> Domain.KinematicStructure
renderKinematicStructure _ value = value

data WipKnownSource
  = WipKnownSource
      { sourceId :: !(WipSourceItem)
      , name :: !(WipLabel)
      }

renderKnownSource :: Span.RenderedStrings -> WipKnownSource -> Domain.KnownSource
renderKnownSource strings (WipKnownSource field_sourceId field_name) =
  Domain.KnownSource (renderSourceItem strings field_sourceId) (renderLabel strings field_name)

data WipLanguage
  = WipLanguage
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderLanguage :: Span.RenderedStrings -> WipLanguage -> Domain.Language
renderLanguage strings (WipLanguage field_name field_description) =
  Domain.Language (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipLanguageAssignment = Domain.LanguageAssignment
renderLanguageAssignment :: Span.RenderedStrings -> WipLanguageAssignment -> Domain.LanguageAssignment
renderLanguageAssignment _ value = value

data WipLeaderCurve
  = WipLeaderCurve
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.Curve))
      }

renderLeaderCurve :: Span.RenderedStrings -> WipLeaderCurve -> Domain.LeaderCurve
renderLeaderCurve strings (WipLeaderCurve field_name field_styles field_item) =
  Domain.LeaderCurve (renderLabel strings field_name) (field_styles) (field_item)

data WipLeaderDirectedCallout
  = WipLeaderDirectedCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderLeaderDirectedCallout :: Span.RenderedStrings -> WipLeaderDirectedCallout -> Domain.LeaderDirectedCallout
renderLeaderDirectedCallout strings (WipLeaderDirectedCallout field_name field_contents) =
  Domain.LeaderDirectedCallout (renderLabel strings field_name) (field_contents)

data WipLeaderDirectedDimension
  = WipLeaderDirectedDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderLeaderDirectedDimension :: Span.RenderedStrings -> WipLeaderDirectedDimension -> Domain.LeaderDirectedDimension
renderLeaderDirectedDimension strings (WipLeaderDirectedDimension field_name field_contents) =
  Domain.LeaderDirectedDimension (renderLabel strings field_name) (field_contents)

data WipLeaderTerminator
  = WipLeaderTerminator
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationSymbolOccurrenceItem)
      , annotatedCurve :: !(M.Ref (Domain.AnnotationCurveOccurrence))
      }

renderLeaderTerminator :: Span.RenderedStrings -> WipLeaderTerminator -> Domain.LeaderTerminator
renderLeaderTerminator strings (WipLeaderTerminator field_name field_styles field_item field_annotatedCurve) =
  Domain.LeaderTerminator (renderLabel strings field_name) (field_styles) (field_item) (field_annotatedCurve)

type WipLengthFunction = Domain.LengthFunction
renderLengthFunction :: Span.RenderedStrings -> WipLengthFunction -> Domain.LengthFunction
renderLengthFunction _ value = value

data WipLengthMeasureWithUnit
  = WipLengthMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderLengthMeasureWithUnit :: Span.RenderedStrings -> WipLengthMeasureWithUnit -> Domain.LengthMeasureWithUnit
renderLengthMeasureWithUnit strings (WipLengthMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.LengthMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipLengthUnit = Domain.LengthUnit
renderLengthUnit :: Span.RenderedStrings -> WipLengthUnit -> Domain.LengthUnit
renderLengthUnit _ value = value

data WipLightSource
  = WipLightSource
      { name :: !(WipLabel)
      , lightColour :: !(M.Ref (Domain.Colour))
      }

renderLightSource :: Span.RenderedStrings -> WipLightSource -> Domain.LightSource
renderLightSource strings (WipLightSource field_name field_lightColour) =
  Domain.LightSource (renderLabel strings field_name) (field_lightColour)

data WipLightSourceAmbient
  = WipLightSourceAmbient
      { name :: !(WipLabel)
      , lightColour :: !(M.Ref (Domain.Colour))
      }

renderLightSourceAmbient :: Span.RenderedStrings -> WipLightSourceAmbient -> Domain.LightSourceAmbient
renderLightSourceAmbient strings (WipLightSourceAmbient field_name field_lightColour) =
  Domain.LightSourceAmbient (renderLabel strings field_name) (field_lightColour)

data WipLightSourceDirectional
  = WipLightSourceDirectional
      { name :: !(WipLabel)
      , lightColour :: !(M.Ref (Domain.Colour))
      , orientation :: !(M.Ref (Domain.Direction))
      }

renderLightSourceDirectional :: Span.RenderedStrings -> WipLightSourceDirectional -> Domain.LightSourceDirectional
renderLightSourceDirectional strings (WipLightSourceDirectional field_name field_lightColour field_orientation) =
  Domain.LightSourceDirectional (renderLabel strings field_name) (field_lightColour) (field_orientation)

data WipLightSourcePositional
  = WipLightSourcePositional
      { name :: !(WipLabel)
      , lightColour :: !(M.Ref (Domain.Colour))
      , position :: !(M.Ref (Domain.CartesianPoint))
      , constantAttenuation :: !(P.Double)
      , distanceAttenuation :: !(P.Double)
      }

renderLightSourcePositional :: Span.RenderedStrings -> WipLightSourcePositional -> Domain.LightSourcePositional
renderLightSourcePositional strings (WipLightSourcePositional field_name field_lightColour field_position field_constantAttenuation field_distanceAttenuation) =
  Domain.LightSourcePositional (renderLabel strings field_name) (field_lightColour) (field_position) (field_constantAttenuation) (field_distanceAttenuation)

data WipLightSourceSpot
  = WipLightSourceSpot
      { name :: !(WipLabel)
      , lightColour :: !(M.Ref (Domain.Colour))
      , position :: !(M.Ref (Domain.CartesianPoint))
      , orientation :: !(M.Ref (Domain.Direction))
      , concentrationExponent :: !(P.Double)
      , constantAttenuation :: !(P.Double)
      , distanceAttenuation :: !(P.Double)
      , spreadAngle :: !(Domain.PositivePlaneAngleMeasure)
      }

renderLightSourceSpot :: Span.RenderedStrings -> WipLightSourceSpot -> Domain.LightSourceSpot
renderLightSourceSpot strings (WipLightSourceSpot field_name field_lightColour field_position field_orientation field_concentrationExponent field_constantAttenuation field_distanceAttenuation field_spreadAngle) =
  Domain.LightSourceSpot (renderLabel strings field_name) (field_lightColour) (field_position) (field_orientation) (field_concentrationExponent) (field_constantAttenuation) (field_distanceAttenuation) (field_spreadAngle)

type WipLikeExpression = Domain.LikeExpression
renderLikeExpression :: Span.RenderedStrings -> WipLikeExpression -> Domain.LikeExpression
renderLikeExpression _ value = value

data WipLimitsAndFits
  = WipLimitsAndFits
      { formVariance :: !(WipLabel)
      , zoneVariance :: !(WipLabel)
      , grade :: !(WipLabel)
      , source :: !(WipText)
      }

renderLimitsAndFits :: Span.RenderedStrings -> WipLimitsAndFits -> Domain.LimitsAndFits
renderLimitsAndFits strings (WipLimitsAndFits field_formVariance field_zoneVariance field_grade field_source) =
  Domain.LimitsAndFits (renderLabel strings field_formVariance) (renderLabel strings field_zoneVariance) (renderLabel strings field_grade) (renderText strings field_source)

data WipLine
  = WipLine
      { name :: !(WipLabel)
      , pnt :: !(M.Ref (Domain.CartesianPoint))
      , dir :: !(M.Ref (Domain.Vector))
      }

renderLine :: Span.RenderedStrings -> WipLine -> Domain.Line
renderLine strings (WipLine field_name field_pnt field_dir) =
  Domain.Line (renderLabel strings field_name) (field_pnt) (field_dir)

data WipLineProfileTolerance
  = WipLineProfileTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderLineProfileTolerance :: Span.RenderedStrings -> WipLineProfileTolerance -> Domain.LineProfileTolerance
renderLineProfileTolerance strings (WipLineProfileTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.LineProfileTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

data WipLinearDimension
  = WipLinearDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderLinearDimension :: Span.RenderedStrings -> WipLinearDimension -> Domain.LinearDimension
renderLinearDimension strings (WipLinearDimension field_name field_contents) =
  Domain.LinearDimension (renderLabel strings field_name) (field_contents)

type WipLiteralNumber = Domain.LiteralNumber
renderLiteralNumber :: Span.RenderedStrings -> WipLiteralNumber -> Domain.LiteralNumber
renderLiteralNumber _ value = value

type WipLocalTime = Domain.LocalTime
renderLocalTime :: Span.RenderedStrings -> WipLocalTime -> Domain.LocalTime
renderLocalTime _ value = value

data WipLocationShapeRepresentation
  = WipLocationShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderLocationShapeRepresentation :: Span.RenderedStrings -> WipLocationShapeRepresentation -> Domain.LocationShapeRepresentation
renderLocationShapeRepresentation strings (WipLocationShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.LocationShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipLocator
  = WipLocator
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderLocator :: Span.RenderedStrings -> WipLocator -> Domain.Locator
renderLocator strings (WipLocator field_name field_description) =
  Domain.Locator (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipLog10Function = Domain.Log10Function
renderLog10Function :: Span.RenderedStrings -> WipLog10Function -> Domain.Log10Function
renderLog10Function _ value = value

type WipLog2Function = Domain.Log2Function
renderLog2Function :: Span.RenderedStrings -> WipLog2Function -> Domain.Log2Function
renderLog2Function _ value = value

type WipLogFunction = Domain.LogFunction
renderLogFunction :: Span.RenderedStrings -> WipLogFunction -> Domain.LogFunction
renderLogFunction _ value = value

data WipLoop
  = WipLoop
      { name :: !(WipLabel)
      }

renderLoop :: Span.RenderedStrings -> WipLoop -> Domain.Loop
renderLoop strings (WipLoop field_name) =
  Domain.Loop (renderLabel strings field_name)

data WipLotEffectivity
  = WipLotEffectivity
      { id :: !(WipIdentifier)
      , effectivityLotId :: !(WipIdentifier)
      , effectivityLotSize :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderLotEffectivity :: Span.RenderedStrings -> WipLotEffectivity -> Domain.LotEffectivity
renderLotEffectivity strings (WipLotEffectivity field_id field_effectivityLotId field_effectivityLotSize) =
  Domain.LotEffectivity (renderIdentifier strings field_id) (renderIdentifier strings field_effectivityLotId) (field_effectivityLotSize)

data WipLuminousIntensityMeasureWithUnit
  = WipLuminousIntensityMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderLuminousIntensityMeasureWithUnit :: Span.RenderedStrings -> WipLuminousIntensityMeasureWithUnit -> Domain.LuminousIntensityMeasureWithUnit
renderLuminousIntensityMeasureWithUnit strings (WipLuminousIntensityMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.LuminousIntensityMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipLuminousIntensityUnit = Domain.LuminousIntensityUnit
renderLuminousIntensityUnit :: Span.RenderedStrings -> WipLuminousIntensityUnit -> Domain.LuminousIntensityUnit
renderLuminousIntensityUnit _ value = value

data WipMakeFromUsageOption
  = WipMakeFromUsageOption
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , ranking :: !(I.Int64)
      , rankingRationale :: !(WipText)
      , quantity :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderMakeFromUsageOption :: Span.RenderedStrings -> WipMakeFromUsageOption -> Domain.MakeFromUsageOption
renderMakeFromUsageOption strings (WipMakeFromUsageOption field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_ranking field_rankingRationale field_quantity) =
  Domain.MakeFromUsageOption (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (field_ranking) (renderText strings field_rankingRationale) (field_quantity)

data WipManifoldSolidBrep
  = WipManifoldSolidBrep
      { name :: !(WipLabel)
      , outer :: !(M.Ref (Domain.ClosedShell))
      }

renderManifoldSolidBrep :: Span.RenderedStrings -> WipManifoldSolidBrep -> Domain.ManifoldSolidBrep
renderManifoldSolidBrep strings (WipManifoldSolidBrep field_name field_outer) =
  Domain.ManifoldSolidBrep (renderLabel strings field_name) (field_outer)

data WipManifoldSubsurfaceShapeRepresentation
  = WipManifoldSubsurfaceShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderManifoldSubsurfaceShapeRepresentation :: Span.RenderedStrings -> WipManifoldSubsurfaceShapeRepresentation -> Domain.ManifoldSubsurfaceShapeRepresentation
renderManifoldSubsurfaceShapeRepresentation strings (WipManifoldSubsurfaceShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.ManifoldSubsurfaceShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipManifoldSurfaceShapeRepresentation
  = WipManifoldSurfaceShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderManifoldSurfaceShapeRepresentation :: Span.RenderedStrings -> WipManifoldSurfaceShapeRepresentation -> Domain.ManifoldSurfaceShapeRepresentation
renderManifoldSurfaceShapeRepresentation strings (WipManifoldSurfaceShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.ManifoldSurfaceShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipMappedItem
  = WipMappedItem
      { name :: !(WipLabel)
      , mappingSource :: !(M.Ref (Domain.RepresentationMap))
      , mappingTarget :: !(M.Ref (Domain.RepresentationItem))
      }

renderMappedItem :: Span.RenderedStrings -> WipMappedItem -> Domain.MappedItem
renderMappedItem strings (WipMappedItem field_name field_mappingSource field_mappingTarget) =
  Domain.MappedItem (renderLabel strings field_name) (field_mappingSource) (field_mappingTarget)

data WipMassMeasureWithUnit
  = WipMassMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderMassMeasureWithUnit :: Span.RenderedStrings -> WipMassMeasureWithUnit -> Domain.MassMeasureWithUnit
renderMassMeasureWithUnit strings (WipMassMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.MassMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipMassUnit = Domain.MassUnit
renderMassUnit :: Span.RenderedStrings -> WipMassUnit -> Domain.MassUnit
renderMassUnit _ value = value

data WipMaterialDesignation
  = WipMaterialDesignation
      { name :: !(WipLabel)
      , definitions :: !(S.SmallArray (Domain.CharacterizedDefinition))
      }

renderMaterialDesignation :: Span.RenderedStrings -> WipMaterialDesignation -> Domain.MaterialDesignation
renderMaterialDesignation strings (WipMaterialDesignation field_name field_definitions) =
  Domain.MaterialDesignation (renderLabel strings field_name) (field_definitions)

data WipMaterialDesignationCharacterization
  = WipMaterialDesignationCharacterization
      { name :: !(WipLabel)
      , description :: !(WipText)
      , designation :: !(M.Ref (Domain.MaterialDesignation))
      , property :: !(Domain.CharacterizedMaterialProperty)
      }

renderMaterialDesignationCharacterization :: Span.RenderedStrings -> WipMaterialDesignationCharacterization -> Domain.MaterialDesignationCharacterization
renderMaterialDesignationCharacterization strings (WipMaterialDesignationCharacterization field_name field_description field_designation field_property) =
  Domain.MaterialDesignationCharacterization (renderLabel strings field_name) (renderText strings field_description) (field_designation) (field_property)

data WipMaterialProperty
  = WipMaterialProperty
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      }

renderMaterialProperty :: Span.RenderedStrings -> WipMaterialProperty -> Domain.MaterialProperty
renderMaterialProperty strings (WipMaterialProperty field_name field_description field_definition) =
  Domain.MaterialProperty (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition)

type WipMaterialPropertyRepresentation = Domain.MaterialPropertyRepresentation
renderMaterialPropertyRepresentation :: Span.RenderedStrings -> WipMaterialPropertyRepresentation -> Domain.MaterialPropertyRepresentation
renderMaterialPropertyRepresentation _ value = value

type WipMaximumFunction = Domain.MaximumFunction
renderMaximumFunction :: Span.RenderedStrings -> WipMaximumFunction -> Domain.MaximumFunction
renderMaximumFunction _ value = value

data WipMeasureQualification
  = WipMeasureQualification
      { name :: !(WipLabel)
      , description :: !(WipText)
      , qualifiedMeasure :: !(M.Ref (Domain.MeasureWithUnit))
      , qualifiers :: !(S.SmallArray (Domain.ValueQualifier))
      }

renderMeasureQualification :: Span.RenderedStrings -> WipMeasureQualification -> Domain.MeasureQualification
renderMeasureQualification strings (WipMeasureQualification field_name field_description field_qualifiedMeasure field_qualifiers) =
  Domain.MeasureQualification (renderLabel strings field_name) (renderText strings field_description) (field_qualifiedMeasure) (field_qualifiers)

data WipMeasureRepresentationItem
  = WipMeasureRepresentationItem
      { name :: !(WipLabel)
      , valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderMeasureRepresentationItem :: Span.RenderedStrings -> WipMeasureRepresentationItem -> Domain.MeasureRepresentationItem
renderMeasureRepresentationItem strings (WipMeasureRepresentationItem field_name field_valueComponent field_unitComponent) =
  Domain.MeasureRepresentationItem (renderLabel strings field_name) (renderMeasureValue strings field_valueComponent) (field_unitComponent)

data WipMeasureWithUnit
  = WipMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderMeasureWithUnit :: Span.RenderedStrings -> WipMeasureWithUnit -> Domain.MeasureWithUnit
renderMeasureWithUnit strings (WipMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.MeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

data WipMechanicalDesignGeometricPresentationArea
  = WipMechanicalDesignGeometricPresentationArea
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderMechanicalDesignGeometricPresentationArea :: Span.RenderedStrings -> WipMechanicalDesignGeometricPresentationArea -> Domain.MechanicalDesignGeometricPresentationArea
renderMechanicalDesignGeometricPresentationArea strings (WipMechanicalDesignGeometricPresentationArea field_name field_items field_contextOfItems) =
  Domain.MechanicalDesignGeometricPresentationArea (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipMechanicalDesignGeometricPresentationRepresentation
  = WipMechanicalDesignGeometricPresentationRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderMechanicalDesignGeometricPresentationRepresentation :: Span.RenderedStrings -> WipMechanicalDesignGeometricPresentationRepresentation -> Domain.MechanicalDesignGeometricPresentationRepresentation
renderMechanicalDesignGeometricPresentationRepresentation strings (WipMechanicalDesignGeometricPresentationRepresentation field_name field_items field_contextOfItems) =
  Domain.MechanicalDesignGeometricPresentationRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipMechanism = Domain.Mechanism
renderMechanism :: Span.RenderedStrings -> WipMechanism -> Domain.Mechanism
renderMechanism _ value = value

data WipMechanismBasePlacement
  = WipMechanismBasePlacement
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , transformationOperator :: !(M.Ref (Domain.CartesianTransformationOperator3D))
      , baseOfMechanism :: !(M.Ref (Domain.Mechanism))
      }

renderMechanismBasePlacement :: Span.RenderedStrings -> WipMechanismBasePlacement -> Domain.MechanismBasePlacement
renderMechanismBasePlacement strings (WipMechanismBasePlacement field_name field_description field_rep1 field_transformationOperator field_baseOfMechanism) =
  Domain.MechanismBasePlacement (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_transformationOperator) (field_baseOfMechanism)

type WipMinimumFunction = Domain.MinimumFunction
renderMinimumFunction :: Span.RenderedStrings -> WipMinimumFunction -> Domain.MinimumFunction
renderMinimumFunction _ value = value

type WipMinusExpression = Domain.MinusExpression
renderMinusExpression :: Span.RenderedStrings -> WipMinusExpression -> Domain.MinusExpression
renderMinusExpression _ value = value

type WipMinusFunction = Domain.MinusFunction
renderMinusFunction :: Span.RenderedStrings -> WipMinusFunction -> Domain.MinusFunction
renderMinusFunction _ value = value

type WipModExpression = Domain.ModExpression
renderModExpression :: Span.RenderedStrings -> WipModExpression -> Domain.ModExpression
renderModExpression _ value = value

data WipModifiedGeometricTolerance
  = WipModifiedGeometricTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , modifier :: !(Domain.LimitCondition)
      }

renderModifiedGeometricTolerance :: Span.RenderedStrings -> WipModifiedGeometricTolerance -> Domain.ModifiedGeometricTolerance
renderModifiedGeometricTolerance strings (WipModifiedGeometricTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_modifier) =
  Domain.ModifiedGeometricTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_modifier)

data WipModifiedPattern
  = WipModifiedPattern
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderModifiedPattern :: Span.RenderedStrings -> WipModifiedPattern -> Domain.ModifiedPattern
renderModifiedPattern strings (WipModifiedPattern field_name field_description) =
  Domain.ModifiedPattern (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipMomentsOfInertiaRepresentation
  = WipMomentsOfInertiaRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderMomentsOfInertiaRepresentation :: Span.RenderedStrings -> WipMomentsOfInertiaRepresentation -> Domain.MomentsOfInertiaRepresentation
renderMomentsOfInertiaRepresentation strings (WipMomentsOfInertiaRepresentation field_name field_items field_contextOfItems) =
  Domain.MomentsOfInertiaRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipMotionLinkRelationship
  = WipMotionLinkRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.FoundedKinematicPath))
      , rep2 :: !(M.Ref (Domain.KinematicLinkRepresentation))
      , relatedFrame :: !(Domain.RigidPlacement)
      }

renderMotionLinkRelationship :: Span.RenderedStrings -> WipMotionLinkRelationship -> Domain.MotionLinkRelationship
renderMotionLinkRelationship strings (WipMotionLinkRelationship field_name field_description field_rep1 field_rep2 field_relatedFrame) =
  Domain.MotionLinkRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2) (field_relatedFrame)

type WipMultExpression = Domain.MultExpression
renderMultExpression :: Span.RenderedStrings -> WipMultExpression -> Domain.MultExpression
renderMultExpression _ value = value

data WipMultiLanguageAttributeAssignment
  = WipMultiLanguageAttributeAssignment
      { attributeName :: !(WipLabel)
      , attributeValue :: !(WipAttributeType)
      , role_ :: !(M.Ref (Domain.AttributeValueRole))
      , items :: !(S.SmallArray (Domain.MultiLanguageAttributeItem))
      }

renderMultiLanguageAttributeAssignment :: Span.RenderedStrings -> WipMultiLanguageAttributeAssignment -> Domain.MultiLanguageAttributeAssignment
renderMultiLanguageAttributeAssignment strings (WipMultiLanguageAttributeAssignment field_attributeName field_attributeValue field_role_ field_items) =
  Domain.MultiLanguageAttributeAssignment (renderLabel strings field_attributeName) (renderAttributeType strings field_attributeValue) (field_role_) (field_items)

type WipMultipleArityBooleanExpression = Domain.MultipleArityBooleanExpression
renderMultipleArityBooleanExpression :: Span.RenderedStrings -> WipMultipleArityBooleanExpression -> Domain.MultipleArityBooleanExpression
renderMultipleArityBooleanExpression _ value = value

type WipMultipleArityFunctionCall = Domain.MultipleArityFunctionCall
renderMultipleArityFunctionCall :: Span.RenderedStrings -> WipMultipleArityFunctionCall -> Domain.MultipleArityFunctionCall
renderMultipleArityFunctionCall _ value = value

type WipMultipleArityGenericExpression = Domain.MultipleArityGenericExpression
renderMultipleArityGenericExpression :: Span.RenderedStrings -> WipMultipleArityGenericExpression -> Domain.MultipleArityGenericExpression
renderMultipleArityGenericExpression _ value = value

type WipMultipleArityNumericExpression = Domain.MultipleArityNumericExpression
renderMultipleArityNumericExpression :: Span.RenderedStrings -> WipMultipleArityNumericExpression -> Domain.MultipleArityNumericExpression
renderMultipleArityNumericExpression _ value = value

data WipNameAssignment
  = WipNameAssignment
      { assignedName :: !(WipLabel)
      }

renderNameAssignment :: Span.RenderedStrings -> WipNameAssignment -> Domain.NameAssignment
renderNameAssignment strings (WipNameAssignment field_assignedName) =
  Domain.NameAssignment (renderLabel strings field_assignedName)

data WipNameAttribute
  = WipNameAttribute
      { attributeValue :: !(WipLabel)
      , namedItem :: !(Domain.NameAttributeSelect)
      }

renderNameAttribute :: Span.RenderedStrings -> WipNameAttribute -> Domain.NameAttribute
renderNameAttribute strings (WipNameAttribute field_attributeValue field_namedItem) =
  Domain.NameAttribute (renderLabel strings field_attributeValue) (field_namedItem)

type WipNamedUnit = Domain.NamedUnit
renderNamedUnit :: Span.RenderedStrings -> WipNamedUnit -> Domain.NamedUnit
renderNamedUnit _ value = value

type WipNamedUnitVariable = Domain.NamedUnitVariable
renderNamedUnitVariable :: Span.RenderedStrings -> WipNamedUnitVariable -> Domain.NamedUnitVariable
renderNamedUnitVariable _ value = value

data WipNextAssemblyUsageOccurrence
  = WipNextAssemblyUsageOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , referenceDesignator :: !(P.Maybe (WipIdentifier))
      }

renderNextAssemblyUsageOccurrence :: Span.RenderedStrings -> WipNextAssemblyUsageOccurrence -> Domain.NextAssemblyUsageOccurrence
renderNextAssemblyUsageOccurrence strings (WipNextAssemblyUsageOccurrence field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_referenceDesignator) =
  Domain.NextAssemblyUsageOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipNgonClosedProfile
  = WipNgonClosedProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderNgonClosedProfile :: Span.RenderedStrings -> WipNgonClosedProfile -> Domain.NgonClosedProfile
renderNgonClosedProfile strings (WipNgonClosedProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.NgonClosedProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipNonManifoldSurfaceShapeRepresentation
  = WipNonManifoldSurfaceShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderNonManifoldSurfaceShapeRepresentation :: Span.RenderedStrings -> WipNonManifoldSurfaceShapeRepresentation -> Domain.NonManifoldSurfaceShapeRepresentation
renderNonManifoldSurfaceShapeRepresentation strings (WipNonManifoldSurfaceShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.NonManifoldSurfaceShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipNotExpression = Domain.NotExpression
renderNotExpression :: Span.RenderedStrings -> WipNotExpression -> Domain.NotExpression
renderNotExpression _ value = value

type WipNumericDefinedFunction = Domain.NumericDefinedFunction
renderNumericDefinedFunction :: Span.RenderedStrings -> WipNumericDefinedFunction -> Domain.NumericDefinedFunction
renderNumericDefinedFunction _ value = value

type WipNumericExpression = Domain.NumericExpression
renderNumericExpression :: Span.RenderedStrings -> WipNumericExpression -> Domain.NumericExpression
renderNumericExpression _ value = value

type WipNumericVariable = Domain.NumericVariable
renderNumericVariable :: Span.RenderedStrings -> WipNumericVariable -> Domain.NumericVariable
renderNumericVariable _ value = value

data WipObjectRole
  = WipObjectRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderObjectRole :: Span.RenderedStrings -> WipObjectRole -> Domain.ObjectRole
renderObjectRole strings (WipObjectRole field_name field_description) =
  Domain.ObjectRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipOddFunction = Domain.OddFunction
renderOddFunction :: Span.RenderedStrings -> WipOddFunction -> Domain.OddFunction
renderOddFunction _ value = value

data WipOffsetCurve2D
  = WipOffsetCurve2D
      { name :: !(WipLabel)
      , basisCurve :: !(M.Ref (Domain.Curve))
      , distance :: !(Domain.LengthMeasure)
      , selfIntersect :: !(M.Logical)
      }

renderOffsetCurve2D :: Span.RenderedStrings -> WipOffsetCurve2D -> Domain.OffsetCurve2D
renderOffsetCurve2D strings (WipOffsetCurve2D field_name field_basisCurve field_distance field_selfIntersect) =
  Domain.OffsetCurve2D (renderLabel strings field_name) (field_basisCurve) (field_distance) (field_selfIntersect)

data WipOffsetCurve3D
  = WipOffsetCurve3D
      { name :: !(WipLabel)
      , basisCurve :: !(M.Ref (Domain.Curve))
      , distance :: !(Domain.LengthMeasure)
      , selfIntersect :: !(M.Logical)
      , refDirection :: !(M.Ref (Domain.Direction))
      }

renderOffsetCurve3D :: Span.RenderedStrings -> WipOffsetCurve3D -> Domain.OffsetCurve3D
renderOffsetCurve3D strings (WipOffsetCurve3D field_name field_basisCurve field_distance field_selfIntersect field_refDirection) =
  Domain.OffsetCurve3D (renderLabel strings field_name) (field_basisCurve) (field_distance) (field_selfIntersect) (field_refDirection)

data WipOffsetSurface
  = WipOffsetSurface
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , distance :: !(Domain.LengthMeasure)
      , selfIntersect :: !(M.Logical)
      }

renderOffsetSurface :: Span.RenderedStrings -> WipOffsetSurface -> Domain.OffsetSurface
renderOffsetSurface strings (WipOffsetSurface field_name field_basisSurface field_distance field_selfIntersect) =
  Domain.OffsetSurface (renderLabel strings field_name) (field_basisSurface) (field_distance) (field_selfIntersect)

data WipOneDirectionRepeatFactor
  = WipOneDirectionRepeatFactor
      { name :: !(WipLabel)
      , repeatFactor :: !(M.Ref (Domain.Vector))
      }

renderOneDirectionRepeatFactor :: Span.RenderedStrings -> WipOneDirectionRepeatFactor -> Domain.OneDirectionRepeatFactor
renderOneDirectionRepeatFactor strings (WipOneDirectionRepeatFactor field_name field_repeatFactor) =
  Domain.OneDirectionRepeatFactor (renderLabel strings field_name) (field_repeatFactor)

data WipOpenPathProfile
  = WipOpenPathProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderOpenPathProfile :: Span.RenderedStrings -> WipOpenPathProfile -> Domain.OpenPathProfile
renderOpenPathProfile strings (WipOpenPathProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.OpenPathProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipOpenShell
  = WipOpenShell
      { name :: !(WipLabel)
      , cfsFaces :: !(A.PrimArray (M.Ref (Domain.Face)))
      }

renderOpenShell :: Span.RenderedStrings -> WipOpenShell -> Domain.OpenShell
renderOpenShell strings (WipOpenShell field_name field_cfsFaces) =
  Domain.OpenShell (renderLabel strings field_name) (field_cfsFaces)

type WipOrExpression = Domain.OrExpression
renderOrExpression :: Span.RenderedStrings -> WipOrExpression -> Domain.OrExpression
renderOrExpression _ value = value

data WipOrdinateDimension
  = WipOrdinateDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderOrdinateDimension :: Span.RenderedStrings -> WipOrdinateDimension -> Domain.OrdinateDimension
renderOrdinateDimension strings (WipOrdinateDimension field_name field_contents) =
  Domain.OrdinateDimension (renderLabel strings field_name) (field_contents)

data WipOrganization
  = WipOrganization
      { id :: !(P.Maybe (WipIdentifier))
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderOrganization :: Span.RenderedStrings -> WipOrganization -> Domain.Organization
renderOrganization strings (WipOrganization field_id field_name field_description) =
  Domain.Organization (case field_id of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) }) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipOrganizationAssignment = Domain.OrganizationAssignment
renderOrganizationAssignment :: Span.RenderedStrings -> WipOrganizationAssignment -> Domain.OrganizationAssignment
renderOrganizationAssignment _ value = value

data WipOrganizationRelationship
  = WipOrganizationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingOrganization :: !(M.Ref (Domain.Organization))
      , relatedOrganization :: !(M.Ref (Domain.Organization))
      }

renderOrganizationRelationship :: Span.RenderedStrings -> WipOrganizationRelationship -> Domain.OrganizationRelationship
renderOrganizationRelationship strings (WipOrganizationRelationship field_name field_description field_relatingOrganization field_relatedOrganization) =
  Domain.OrganizationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingOrganization) (field_relatedOrganization)

data WipOrganizationRole
  = WipOrganizationRole
      { name :: !(WipLabel)
      }

renderOrganizationRole :: Span.RenderedStrings -> WipOrganizationRole -> Domain.OrganizationRole
renderOrganizationRole strings (WipOrganizationRole field_name) =
  Domain.OrganizationRole (renderLabel strings field_name)

data WipOrganizationalAddress
  = WipOrganizationalAddress
      { internalLocation :: !(P.Maybe (WipLabel))
      , streetNumber :: !(P.Maybe (WipLabel))
      , street :: !(P.Maybe (WipLabel))
      , postalBox :: !(P.Maybe (WipLabel))
      , town :: !(P.Maybe (WipLabel))
      , region :: !(P.Maybe (WipLabel))
      , postalCode :: !(P.Maybe (WipLabel))
      , country :: !(P.Maybe (WipLabel))
      , facsimileNumber :: !(P.Maybe (WipLabel))
      , telephoneNumber :: !(P.Maybe (WipLabel))
      , electronicMailAddress :: !(P.Maybe (WipLabel))
      , telexNumber :: !(P.Maybe (WipLabel))
      , organizations :: !(A.PrimArray (M.Ref (Domain.Organization)))
      , description :: !(P.Maybe (WipText))
      }

renderOrganizationalAddress :: Span.RenderedStrings -> WipOrganizationalAddress -> Domain.OrganizationalAddress
renderOrganizationalAddress strings (WipOrganizationalAddress field_internalLocation field_streetNumber field_street field_postalBox field_town field_region field_postalCode field_country field_facsimileNumber field_telephoneNumber field_electronicMailAddress field_telexNumber field_organizations field_description) =
  Domain.OrganizationalAddress (case field_internalLocation of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_streetNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_street of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalBox of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_town of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_region of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalCode of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_country of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_facsimileNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telephoneNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_electronicMailAddress of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telexNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (field_organizations) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipOrganizationalProject
  = WipOrganizationalProject
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , responsibleOrganizations :: !(A.PrimArray (M.Ref (Domain.Organization)))
      }

renderOrganizationalProject :: Span.RenderedStrings -> WipOrganizationalProject -> Domain.OrganizationalProject
renderOrganizationalProject strings (WipOrganizationalProject field_name field_description field_responsibleOrganizations) =
  Domain.OrganizationalProject (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_responsibleOrganizations)

type WipOrganizationalProjectAssignment = Domain.OrganizationalProjectAssignment
renderOrganizationalProjectAssignment :: Span.RenderedStrings -> WipOrganizationalProjectAssignment -> Domain.OrganizationalProjectAssignment
renderOrganizationalProjectAssignment _ value = value

data WipOrganizationalProjectRelationship
  = WipOrganizationalProjectRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingOrganizationalProject :: !(M.Ref (Domain.OrganizationalProject))
      , relatedOrganizationalProject :: !(M.Ref (Domain.OrganizationalProject))
      }

renderOrganizationalProjectRelationship :: Span.RenderedStrings -> WipOrganizationalProjectRelationship -> Domain.OrganizationalProjectRelationship
renderOrganizationalProjectRelationship strings (WipOrganizationalProjectRelationship field_name field_description field_relatingOrganizationalProject field_relatedOrganizationalProject) =
  Domain.OrganizationalProjectRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingOrganizationalProject) (field_relatedOrganizationalProject)

data WipOrganizationalProjectRole
  = WipOrganizationalProjectRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderOrganizationalProjectRole :: Span.RenderedStrings -> WipOrganizationalProjectRole -> Domain.OrganizationalProjectRole
renderOrganizationalProjectRole strings (WipOrganizationalProjectRole field_name field_description) =
  Domain.OrganizationalProjectRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipOrientedClosedShell
  = WipOrientedClosedShell
      { name :: !(WipLabel)
      , closedShellElement :: !(M.Ref (Domain.ClosedShell))
      , orientation :: !(P.Bool)
      }

renderOrientedClosedShell :: Span.RenderedStrings -> WipOrientedClosedShell -> Domain.OrientedClosedShell
renderOrientedClosedShell strings (WipOrientedClosedShell field_name field_closedShellElement field_orientation) =
  Domain.OrientedClosedShell (renderLabel strings field_name) (field_closedShellElement) (field_orientation)

data WipOrientedEdge
  = WipOrientedEdge
      { name :: !(WipLabel)
      , edgeElement :: !(M.Ref (Domain.Edge))
      , orientation :: !(P.Bool)
      }

renderOrientedEdge :: Span.RenderedStrings -> WipOrientedEdge -> Domain.OrientedEdge
renderOrientedEdge strings (WipOrientedEdge field_name field_edgeElement field_orientation) =
  Domain.OrientedEdge (renderLabel strings field_name) (field_edgeElement) (field_orientation)

data WipOrientedFace
  = WipOrientedFace
      { name :: !(WipLabel)
      , faceElement :: !(M.Ref (Domain.Face))
      , orientation :: !(P.Bool)
      }

renderOrientedFace :: Span.RenderedStrings -> WipOrientedFace -> Domain.OrientedFace
renderOrientedFace strings (WipOrientedFace field_name field_faceElement field_orientation) =
  Domain.OrientedFace (renderLabel strings field_name) (field_faceElement) (field_orientation)

data WipOrientedOpenShell
  = WipOrientedOpenShell
      { name :: !(WipLabel)
      , openShellElement :: !(M.Ref (Domain.OpenShell))
      , orientation :: !(P.Bool)
      }

renderOrientedOpenShell :: Span.RenderedStrings -> WipOrientedOpenShell -> Domain.OrientedOpenShell
renderOrientedOpenShell strings (WipOrientedOpenShell field_name field_openShellElement field_orientation) =
  Domain.OrientedOpenShell (renderLabel strings field_name) (field_openShellElement) (field_orientation)

data WipOrientedPath
  = WipOrientedPath
      { name :: !(WipLabel)
      , pathElement :: !(M.Ref (Domain.Path))
      , orientation :: !(P.Bool)
      }

renderOrientedPath :: Span.RenderedStrings -> WipOrientedPath -> Domain.OrientedPath
renderOrientedPath strings (WipOrientedPath field_name field_pathElement field_orientation) =
  Domain.OrientedPath (renderLabel strings field_name) (field_pathElement) (field_orientation)

data WipOrientedSurface
  = WipOrientedSurface
      { name :: !(WipLabel)
      , orientation :: !(P.Bool)
      }

renderOrientedSurface :: Span.RenderedStrings -> WipOrientedSurface -> Domain.OrientedSurface
renderOrientedSurface strings (WipOrientedSurface field_name field_orientation) =
  Domain.OrientedSurface (renderLabel strings field_name) (field_orientation)

data WipOuterBoundaryCurve
  = WipOuterBoundaryCurve
      { name :: !(WipLabel)
      , segments :: !(A.PrimArray (M.Ref (Domain.CompositeCurveSegment)))
      , selfIntersect :: !(M.Logical)
      }

renderOuterBoundaryCurve :: Span.RenderedStrings -> WipOuterBoundaryCurve -> Domain.OuterBoundaryCurve
renderOuterBoundaryCurve strings (WipOuterBoundaryCurve field_name field_segments field_selfIntersect) =
  Domain.OuterBoundaryCurve (renderLabel strings field_name) (field_segments) (field_selfIntersect)

data WipOverRidingStyledItem
  = WipOverRidingStyledItem
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      , overRiddenStyle :: !(M.Ref (Domain.StyledItem))
      }

renderOverRidingStyledItem :: Span.RenderedStrings -> WipOverRidingStyledItem -> Domain.OverRidingStyledItem
renderOverRidingStyledItem strings (WipOverRidingStyledItem field_name field_styles field_item field_overRiddenStyle) =
  Domain.OverRidingStyledItem (renderLabel strings field_name) (field_styles) (field_item) (field_overRiddenStyle)

data WipPackageProductConceptFeature
  = WipPackageProductConceptFeature
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderPackageProductConceptFeature :: Span.RenderedStrings -> WipPackageProductConceptFeature -> Domain.PackageProductConceptFeature
renderPackageProductConceptFeature strings (WipPackageProductConceptFeature field_id field_name field_description) =
  Domain.PackageProductConceptFeature (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipPairActuator
  = WipPairActuator
      { actuatedPair :: !(M.Ref (Domain.KinematicPair))
      , name :: !(WipLabel)
      }

renderPairActuator :: Span.RenderedStrings -> WipPairActuator -> Domain.PairActuator
renderPairActuator strings (WipPairActuator field_actuatedPair field_name) =
  Domain.PairActuator (field_actuatedPair) (renderLabel strings field_name)

type WipPairValue = Domain.PairValue
renderPairValue :: Span.RenderedStrings -> WipPairValue -> Domain.PairValue
renderPairValue _ value = value

data WipParabola
  = WipParabola
      { name :: !(WipLabel)
      , position :: !(Domain.Axis2Placement)
      , focalDist :: !(Domain.LengthMeasure)
      }

renderParabola :: Span.RenderedStrings -> WipParabola -> Domain.Parabola
renderParabola strings (WipParabola field_name field_position field_focalDist) =
  Domain.Parabola (renderLabel strings field_name) (field_position) (field_focalDist)

data WipParallelOffset
  = WipParallelOffset
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , offset :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderParallelOffset :: Span.RenderedStrings -> WipParallelOffset -> Domain.ParallelOffset
renderParallelOffset strings (WipParallelOffset field_name field_description field_ofShape field_productDefinitional field_offset) =
  Domain.ParallelOffset (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (field_offset)

data WipParallelismTolerance
  = WipParallelismTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderParallelismTolerance :: Span.RenderedStrings -> WipParallelismTolerance -> Domain.ParallelismTolerance
renderParallelismTolerance strings (WipParallelismTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.ParallelismTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipParametricRepresentationContext
  = WipParametricRepresentationContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      }

renderParametricRepresentationContext :: Span.RenderedStrings -> WipParametricRepresentationContext -> Domain.ParametricRepresentationContext
renderParametricRepresentationContext strings (WipParametricRepresentationContext field_contextIdentifier field_contextType) =
  Domain.ParametricRepresentationContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType)

data WipPartialCircularProfile
  = WipPartialCircularProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderPartialCircularProfile :: Span.RenderedStrings -> WipPartialCircularProfile -> Domain.PartialCircularProfile
renderPartialCircularProfile strings (WipPartialCircularProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.PartialCircularProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipPath
  = WipPath
      { name :: !(WipLabel)
      , edgeList :: !(A.PrimArray (M.Ref (Domain.OrientedEdge)))
      }

renderPath :: Span.RenderedStrings -> WipPath -> Domain.Path
renderPath strings (WipPath field_name field_edgeList) =
  Domain.Path (renderLabel strings field_name) (field_edgeList)

data WipPathFeatureComponent
  = WipPathFeatureComponent
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderPathFeatureComponent :: Span.RenderedStrings -> WipPathFeatureComponent -> Domain.PathFeatureComponent
renderPathFeatureComponent strings (WipPathFeatureComponent field_name field_description field_ofShape field_productDefinitional) =
  Domain.PathFeatureComponent (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipPathShapeRepresentation
  = WipPathShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderPathShapeRepresentation :: Span.RenderedStrings -> WipPathShapeRepresentation -> Domain.PathShapeRepresentation
renderPathShapeRepresentation strings (WipPathShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.PathShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipPatternOffsetMembership
  = WipPatternOffsetMembership
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderPatternOffsetMembership :: Span.RenderedStrings -> WipPatternOffsetMembership -> Domain.PatternOffsetMembership
renderPatternOffsetMembership strings (WipPatternOffsetMembership field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.PatternOffsetMembership (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipPatternOmitMembership
  = WipPatternOmitMembership
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderPatternOmitMembership :: Span.RenderedStrings -> WipPatternOmitMembership -> Domain.PatternOmitMembership
renderPatternOmitMembership strings (WipPatternOmitMembership field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.PatternOmitMembership (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipPcurve
  = WipPcurve
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , referenceToCurve :: !(M.Ref (Domain.DefinitionalRepresentation))
      }

renderPcurve :: Span.RenderedStrings -> WipPcurve -> Domain.Pcurve
renderPcurve strings (WipPcurve field_name field_basisSurface field_referenceToCurve) =
  Domain.Pcurve (renderLabel strings field_name) (field_basisSurface) (field_referenceToCurve)

data WipPerpendicularTo
  = WipPerpendicularTo
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderPerpendicularTo :: Span.RenderedStrings -> WipPerpendicularTo -> Domain.PerpendicularTo
renderPerpendicularTo strings (WipPerpendicularTo field_name field_description field_ofShape field_productDefinitional) =
  Domain.PerpendicularTo (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipPerpendicularityTolerance
  = WipPerpendicularityTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderPerpendicularityTolerance :: Span.RenderedStrings -> WipPerpendicularityTolerance -> Domain.PerpendicularityTolerance
renderPerpendicularityTolerance strings (WipPerpendicularityTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.PerpendicularityTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipPerson
  = WipPerson
      { id :: !(WipIdentifier)
      , lastName :: !(P.Maybe (WipLabel))
      , firstName :: !(P.Maybe (WipLabel))
      , middleNames :: !(P.Maybe (S.SmallArray (WipLabel)))
      , prefixTitles :: !(P.Maybe (S.SmallArray (WipLabel)))
      , suffixTitles :: !(P.Maybe (S.SmallArray (WipLabel)))
      }

renderPerson :: Span.RenderedStrings -> WipPerson -> Domain.Person
renderPerson strings (WipPerson field_id field_lastName field_firstName field_middleNames field_prefixTitles field_suffixTitles) =
  Domain.Person (renderIdentifier strings field_id) (case field_lastName of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_firstName of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_middleNames of { Nothing -> Nothing; Just present -> Just (renderArray0 strings present) }) (case field_prefixTitles of { Nothing -> Nothing; Just present -> Just (renderArray0 strings present) }) (case field_suffixTitles of { Nothing -> Nothing; Just present -> Just (renderArray0 strings present) })

type WipPersonAndOrganization = Domain.PersonAndOrganization
renderPersonAndOrganization :: Span.RenderedStrings -> WipPersonAndOrganization -> Domain.PersonAndOrganization
renderPersonAndOrganization _ value = value

data WipPersonAndOrganizationAddress
  = WipPersonAndOrganizationAddress
      { internalLocation :: !(P.Maybe (WipLabel))
      , streetNumber :: !(P.Maybe (WipLabel))
      , street :: !(P.Maybe (WipLabel))
      , postalBox :: !(P.Maybe (WipLabel))
      , town :: !(P.Maybe (WipLabel))
      , region :: !(P.Maybe (WipLabel))
      , postalCode :: !(P.Maybe (WipLabel))
      , country :: !(P.Maybe (WipLabel))
      , facsimileNumber :: !(P.Maybe (WipLabel))
      , telephoneNumber :: !(P.Maybe (WipLabel))
      , electronicMailAddress :: !(P.Maybe (WipLabel))
      , telexNumber :: !(P.Maybe (WipLabel))
      , organizations :: !(A.PrimArray (M.Ref (Domain.Organization)))
      , organizationalAddressDescription :: !(P.Maybe (WipText))
      , people :: !(A.PrimArray (M.Ref (Domain.Person)))
      , personalAddressDescription :: !(P.Maybe (WipText))
      }

renderPersonAndOrganizationAddress :: Span.RenderedStrings -> WipPersonAndOrganizationAddress -> Domain.PersonAndOrganizationAddress
renderPersonAndOrganizationAddress strings (WipPersonAndOrganizationAddress field_internalLocation field_streetNumber field_street field_postalBox field_town field_region field_postalCode field_country field_facsimileNumber field_telephoneNumber field_electronicMailAddress field_telexNumber field_organizations field_organizationalAddressDescription field_people field_personalAddressDescription) =
  Domain.PersonAndOrganizationAddress (case field_internalLocation of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_streetNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_street of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalBox of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_town of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_region of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalCode of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_country of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_facsimileNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telephoneNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_electronicMailAddress of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telexNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (field_organizations) (case field_organizationalAddressDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_people) (case field_personalAddressDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipPersonAndOrganizationAssignment = Domain.PersonAndOrganizationAssignment
renderPersonAndOrganizationAssignment :: Span.RenderedStrings -> WipPersonAndOrganizationAssignment -> Domain.PersonAndOrganizationAssignment
renderPersonAndOrganizationAssignment _ value = value

data WipPersonAndOrganizationRole
  = WipPersonAndOrganizationRole
      { name :: !(WipLabel)
      }

renderPersonAndOrganizationRole :: Span.RenderedStrings -> WipPersonAndOrganizationRole -> Domain.PersonAndOrganizationRole
renderPersonAndOrganizationRole strings (WipPersonAndOrganizationRole field_name) =
  Domain.PersonAndOrganizationRole (renderLabel strings field_name)

data WipPersonalAddress
  = WipPersonalAddress
      { internalLocation :: !(P.Maybe (WipLabel))
      , streetNumber :: !(P.Maybe (WipLabel))
      , street :: !(P.Maybe (WipLabel))
      , postalBox :: !(P.Maybe (WipLabel))
      , town :: !(P.Maybe (WipLabel))
      , region :: !(P.Maybe (WipLabel))
      , postalCode :: !(P.Maybe (WipLabel))
      , country :: !(P.Maybe (WipLabel))
      , facsimileNumber :: !(P.Maybe (WipLabel))
      , telephoneNumber :: !(P.Maybe (WipLabel))
      , electronicMailAddress :: !(P.Maybe (WipLabel))
      , telexNumber :: !(P.Maybe (WipLabel))
      , people :: !(A.PrimArray (M.Ref (Domain.Person)))
      , description :: !(P.Maybe (WipText))
      }

renderPersonalAddress :: Span.RenderedStrings -> WipPersonalAddress -> Domain.PersonalAddress
renderPersonalAddress strings (WipPersonalAddress field_internalLocation field_streetNumber field_street field_postalBox field_town field_region field_postalCode field_country field_facsimileNumber field_telephoneNumber field_electronicMailAddress field_telexNumber field_people field_description) =
  Domain.PersonalAddress (case field_internalLocation of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_streetNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_street of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalBox of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_town of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_region of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalCode of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_country of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_facsimileNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telephoneNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_electronicMailAddress of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telexNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (field_people) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipPhysicallyModelledProductDefinition
  = WipPhysicallyModelledProductDefinition
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , formation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , frameOfReference :: !(M.Ref (Domain.ProductDefinitionContext))
      , documentationIds :: !(A.PrimArray (M.Ref (Domain.Document)))
      }

renderPhysicallyModelledProductDefinition :: Span.RenderedStrings -> WipPhysicallyModelledProductDefinition -> Domain.PhysicallyModelledProductDefinition
renderPhysicallyModelledProductDefinition strings (WipPhysicallyModelledProductDefinition field_id field_description field_formation field_frameOfReference field_documentationIds) =
  Domain.PhysicallyModelledProductDefinition (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_formation) (field_frameOfReference) (field_documentationIds)

data WipPlacedDatumTargetFeature
  = WipPlacedDatumTargetFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , targetId :: !(WipIdentifier)
      }

renderPlacedDatumTargetFeature :: Span.RenderedStrings -> WipPlacedDatumTargetFeature -> Domain.PlacedDatumTargetFeature
renderPlacedDatumTargetFeature strings (WipPlacedDatumTargetFeature field_name field_description field_ofShape field_productDefinitional field_targetId) =
  Domain.PlacedDatumTargetFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (renderIdentifier strings field_targetId)

data WipPlacedFeature
  = WipPlacedFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderPlacedFeature :: Span.RenderedStrings -> WipPlacedFeature -> Domain.PlacedFeature
renderPlacedFeature strings (WipPlacedFeature field_name field_description field_ofShape field_productDefinitional) =
  Domain.PlacedFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipPlacement
  = WipPlacement
      { name :: !(WipLabel)
      , location :: !(M.Ref (Domain.CartesianPoint))
      }

renderPlacement :: Span.RenderedStrings -> WipPlacement -> Domain.Placement
renderPlacement strings (WipPlacement field_name field_location) =
  Domain.Placement (renderLabel strings field_name) (field_location)

data WipPlanarBox
  = WipPlanarBox
      { name :: !(WipLabel)
      , sizeInX :: !(Domain.LengthMeasure)
      , sizeInY :: !(Domain.LengthMeasure)
      , placement :: !(Domain.Axis2Placement)
      }

renderPlanarBox :: Span.RenderedStrings -> WipPlanarBox -> Domain.PlanarBox
renderPlanarBox strings (WipPlanarBox field_name field_sizeInX field_sizeInY field_placement) =
  Domain.PlanarBox (renderLabel strings field_name) (field_sizeInX) (field_sizeInY) (field_placement)

data WipPlanarCurvePair
  = WipPlanarCurvePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , curve1 :: !(M.Ref (Domain.Curve))
      , curve2 :: !(M.Ref (Domain.Curve))
      , orientation :: !(P.Bool)
      }

renderPlanarCurvePair :: Span.RenderedStrings -> WipPlanarCurvePair -> Domain.PlanarCurvePair
renderPlanarCurvePair strings (WipPlanarCurvePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_curve1 field_curve2 field_orientation) =
  Domain.PlanarCurvePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_curve1) (field_curve2) (field_orientation)

type WipPlanarCurvePairRange = Domain.PlanarCurvePairRange
renderPlanarCurvePairRange :: Span.RenderedStrings -> WipPlanarCurvePairRange -> Domain.PlanarCurvePairRange
renderPlanarCurvePairRange _ value = value

data WipPlanarExtent
  = WipPlanarExtent
      { name :: !(WipLabel)
      , sizeInX :: !(Domain.LengthMeasure)
      , sizeInY :: !(Domain.LengthMeasure)
      }

renderPlanarExtent :: Span.RenderedStrings -> WipPlanarExtent -> Domain.PlanarExtent
renderPlanarExtent strings (WipPlanarExtent field_name field_sizeInX field_sizeInY) =
  Domain.PlanarExtent (renderLabel strings field_name) (field_sizeInX) (field_sizeInY)

data WipPlanarPair
  = WipPlanarPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderPlanarPair :: Span.RenderedStrings -> WipPlanarPair -> Domain.PlanarPair
renderPlanarPair strings (WipPlanarPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.PlanarPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipPlanarPairRange = Domain.PlanarPairRange
renderPlanarPairRange :: Span.RenderedStrings -> WipPlanarPairRange -> Domain.PlanarPairRange
renderPlanarPairRange _ value = value

type WipPlanarPairValue = Domain.PlanarPairValue
renderPlanarPairValue :: Span.RenderedStrings -> WipPlanarPairValue -> Domain.PlanarPairValue
renderPlanarPairValue _ value = value

data WipPlanarShapeRepresentation
  = WipPlanarShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderPlanarShapeRepresentation :: Span.RenderedStrings -> WipPlanarShapeRepresentation -> Domain.PlanarShapeRepresentation
renderPlanarShapeRepresentation strings (WipPlanarShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.PlanarShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipPlane
  = WipPlane
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      }

renderPlane :: Span.RenderedStrings -> WipPlane -> Domain.Plane
renderPlane strings (WipPlane field_name field_position) =
  Domain.Plane (renderLabel strings field_name) (field_position)

data WipPlaneAngleMeasureWithUnit
  = WipPlaneAngleMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderPlaneAngleMeasureWithUnit :: Span.RenderedStrings -> WipPlaneAngleMeasureWithUnit -> Domain.PlaneAngleMeasureWithUnit
renderPlaneAngleMeasureWithUnit strings (WipPlaneAngleMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.PlaneAngleMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipPlaneAngleUnit = Domain.PlaneAngleUnit
renderPlaneAngleUnit :: Span.RenderedStrings -> WipPlaneAngleUnit -> Domain.PlaneAngleUnit
renderPlaneAngleUnit _ value = value

type WipPlusExpression = Domain.PlusExpression
renderPlusExpression :: Span.RenderedStrings -> WipPlusExpression -> Domain.PlusExpression
renderPlusExpression _ value = value

type WipPlusMinusTolerance = Domain.PlusMinusTolerance
renderPlusMinusTolerance :: Span.RenderedStrings -> WipPlusMinusTolerance -> Domain.PlusMinusTolerance
renderPlusMinusTolerance _ value = value

data WipPocket
  = WipPocket
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderPocket :: Span.RenderedStrings -> WipPocket -> Domain.Pocket
renderPocket strings (WipPocket field_name field_description) =
  Domain.Pocket (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipPocketBottom
  = WipPocketBottom
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderPocketBottom :: Span.RenderedStrings -> WipPocketBottom -> Domain.PocketBottom
renderPocketBottom strings (WipPocketBottom field_name field_description field_ofShape field_productDefinitional) =
  Domain.PocketBottom (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipPoint
  = WipPoint
      { name :: !(WipLabel)
      }

renderPoint :: Span.RenderedStrings -> WipPoint -> Domain.Point
renderPoint strings (WipPoint field_name) =
  Domain.Point (renderLabel strings field_name)

data WipPointOnCurve
  = WipPointOnCurve
      { name :: !(WipLabel)
      , basisCurve :: !(M.Ref (Domain.Curve))
      , pointParameter :: !(Domain.ParameterValue)
      }

renderPointOnCurve :: Span.RenderedStrings -> WipPointOnCurve -> Domain.PointOnCurve
renderPointOnCurve strings (WipPointOnCurve field_name field_basisCurve field_pointParameter) =
  Domain.PointOnCurve (renderLabel strings field_name) (field_basisCurve) (field_pointParameter)

data WipPointOnPlanarCurvePair
  = WipPointOnPlanarCurvePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , pairCurve :: !(M.Ref (Domain.Curve))
      , orientation :: !(P.Bool)
      }

renderPointOnPlanarCurvePair :: Span.RenderedStrings -> WipPointOnPlanarCurvePair -> Domain.PointOnPlanarCurvePair
renderPointOnPlanarCurvePair strings (WipPointOnPlanarCurvePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_pairCurve field_orientation) =
  Domain.PointOnPlanarCurvePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_pairCurve) (field_orientation)

type WipPointOnPlanarCurvePairRange = Domain.PointOnPlanarCurvePairRange
renderPointOnPlanarCurvePairRange :: Span.RenderedStrings -> WipPointOnPlanarCurvePairRange -> Domain.PointOnPlanarCurvePairRange
renderPointOnPlanarCurvePairRange _ value = value

type WipPointOnPlanarCurvePairValue = Domain.PointOnPlanarCurvePairValue
renderPointOnPlanarCurvePairValue :: Span.RenderedStrings -> WipPointOnPlanarCurvePairValue -> Domain.PointOnPlanarCurvePairValue
renderPointOnPlanarCurvePairValue _ value = value

data WipPointOnSurface
  = WipPointOnSurface
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , pointParameterU :: !(Domain.ParameterValue)
      , pointParameterV :: !(Domain.ParameterValue)
      }

renderPointOnSurface :: Span.RenderedStrings -> WipPointOnSurface -> Domain.PointOnSurface
renderPointOnSurface strings (WipPointOnSurface field_name field_basisSurface field_pointParameterU field_pointParameterV) =
  Domain.PointOnSurface (renderLabel strings field_name) (field_basisSurface) (field_pointParameterU) (field_pointParameterV)

data WipPointOnSurfacePair
  = WipPointOnSurfacePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , pairSurface :: !(M.Ref (Domain.Surface))
      }

renderPointOnSurfacePair :: Span.RenderedStrings -> WipPointOnSurfacePair -> Domain.PointOnSurfacePair
renderPointOnSurfacePair strings (WipPointOnSurfacePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_pairSurface) =
  Domain.PointOnSurfacePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_pairSurface)

type WipPointOnSurfacePairRange = Domain.PointOnSurfacePairRange
renderPointOnSurfacePairRange :: Span.RenderedStrings -> WipPointOnSurfacePairRange -> Domain.PointOnSurfacePairRange
renderPointOnSurfacePairRange _ value = value

type WipPointOnSurfacePairValue = Domain.PointOnSurfacePairValue
renderPointOnSurfacePairValue :: Span.RenderedStrings -> WipPointOnSurfacePairValue -> Domain.PointOnSurfacePairValue
renderPointOnSurfacePairValue _ value = value

data WipPointPlacementShapeRepresentation
  = WipPointPlacementShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderPointPlacementShapeRepresentation :: Span.RenderedStrings -> WipPointPlacementShapeRepresentation -> Domain.PointPlacementShapeRepresentation
renderPointPlacementShapeRepresentation strings (WipPointPlacementShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.PointPlacementShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipPointReplica
  = WipPointReplica
      { name :: !(WipLabel)
      , parentPt :: !(M.Ref (Domain.Point))
      , transformation :: !(M.Ref (Domain.CartesianTransformationOperator))
      }

renderPointReplica :: Span.RenderedStrings -> WipPointReplica -> Domain.PointReplica
renderPointReplica strings (WipPointReplica field_name field_parentPt field_transformation) =
  Domain.PointReplica (renderLabel strings field_name) (field_parentPt) (field_transformation)

data WipPointStyle
  = WipPointStyle
      { name :: !(WipLabel)
      , marker :: !(Domain.MarkerSelect)
      , markerSize :: !(WipSizeSelect)
      , markerColour :: !(M.Ref (Domain.Colour))
      }

renderPointStyle :: Span.RenderedStrings -> WipPointStyle -> Domain.PointStyle
renderPointStyle strings (WipPointStyle field_name field_marker field_markerSize field_markerColour) =
  Domain.PointStyle (renderLabel strings field_name) (field_marker) (renderSizeSelect strings field_markerSize) (field_markerColour)

data WipPolyLoop
  = WipPolyLoop
      { name :: !(WipLabel)
      , polygon :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      }

renderPolyLoop :: Span.RenderedStrings -> WipPolyLoop -> Domain.PolyLoop
renderPolyLoop strings (WipPolyLoop field_name field_polygon) =
  Domain.PolyLoop (renderLabel strings field_name) (field_polygon)

data WipPolyline
  = WipPolyline
      { name :: !(WipLabel)
      , points :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      }

renderPolyline :: Span.RenderedStrings -> WipPolyline -> Domain.Polyline
renderPolyline strings (WipPolyline field_name field_points) =
  Domain.Polyline (renderLabel strings field_name) (field_points)

data WipPositionTolerance
  = WipPositionTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderPositionTolerance :: Span.RenderedStrings -> WipPositionTolerance -> Domain.PositionTolerance
renderPositionTolerance strings (WipPositionTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.PositionTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

type WipPowerExpression = Domain.PowerExpression
renderPowerExpression :: Span.RenderedStrings -> WipPowerExpression -> Domain.PowerExpression
renderPowerExpression _ value = value

data WipPreDefinedColour
  = WipPreDefinedColour
      { name :: !(WipLabel)
      }

renderPreDefinedColour :: Span.RenderedStrings -> WipPreDefinedColour -> Domain.PreDefinedColour
renderPreDefinedColour strings (WipPreDefinedColour field_name) =
  Domain.PreDefinedColour (renderLabel strings field_name)

data WipPreDefinedCurveFont
  = WipPreDefinedCurveFont
      { name :: !(WipLabel)
      }

renderPreDefinedCurveFont :: Span.RenderedStrings -> WipPreDefinedCurveFont -> Domain.PreDefinedCurveFont
renderPreDefinedCurveFont strings (WipPreDefinedCurveFont field_name) =
  Domain.PreDefinedCurveFont (renderLabel strings field_name)

data WipPreDefinedDimensionSymbol
  = WipPreDefinedDimensionSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedDimensionSymbol :: Span.RenderedStrings -> WipPreDefinedDimensionSymbol -> Domain.PreDefinedDimensionSymbol
renderPreDefinedDimensionSymbol strings (WipPreDefinedDimensionSymbol field_name) =
  Domain.PreDefinedDimensionSymbol (renderLabel strings field_name)

data WipPreDefinedGeometricalToleranceSymbol
  = WipPreDefinedGeometricalToleranceSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedGeometricalToleranceSymbol :: Span.RenderedStrings -> WipPreDefinedGeometricalToleranceSymbol -> Domain.PreDefinedGeometricalToleranceSymbol
renderPreDefinedGeometricalToleranceSymbol strings (WipPreDefinedGeometricalToleranceSymbol field_name) =
  Domain.PreDefinedGeometricalToleranceSymbol (renderLabel strings field_name)

data WipPreDefinedItem
  = WipPreDefinedItem
      { name :: !(WipLabel)
      }

renderPreDefinedItem :: Span.RenderedStrings -> WipPreDefinedItem -> Domain.PreDefinedItem
renderPreDefinedItem strings (WipPreDefinedItem field_name) =
  Domain.PreDefinedItem (renderLabel strings field_name)

data WipPreDefinedMarker
  = WipPreDefinedMarker
      { name :: !(WipLabel)
      }

renderPreDefinedMarker :: Span.RenderedStrings -> WipPreDefinedMarker -> Domain.PreDefinedMarker
renderPreDefinedMarker strings (WipPreDefinedMarker field_name) =
  Domain.PreDefinedMarker (renderLabel strings field_name)

data WipPreDefinedPointMarkerSymbol
  = WipPreDefinedPointMarkerSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedPointMarkerSymbol :: Span.RenderedStrings -> WipPreDefinedPointMarkerSymbol -> Domain.PreDefinedPointMarkerSymbol
renderPreDefinedPointMarkerSymbol strings (WipPreDefinedPointMarkerSymbol field_name) =
  Domain.PreDefinedPointMarkerSymbol (renderLabel strings field_name)

data WipPreDefinedPresentationStyle
  = WipPreDefinedPresentationStyle
      { name :: !(WipLabel)
      }

renderPreDefinedPresentationStyle :: Span.RenderedStrings -> WipPreDefinedPresentationStyle -> Domain.PreDefinedPresentationStyle
renderPreDefinedPresentationStyle strings (WipPreDefinedPresentationStyle field_name) =
  Domain.PreDefinedPresentationStyle (renderLabel strings field_name)

data WipPreDefinedSurfaceConditionSymbol
  = WipPreDefinedSurfaceConditionSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedSurfaceConditionSymbol :: Span.RenderedStrings -> WipPreDefinedSurfaceConditionSymbol -> Domain.PreDefinedSurfaceConditionSymbol
renderPreDefinedSurfaceConditionSymbol strings (WipPreDefinedSurfaceConditionSymbol field_name) =
  Domain.PreDefinedSurfaceConditionSymbol (renderLabel strings field_name)

data WipPreDefinedSymbol
  = WipPreDefinedSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedSymbol :: Span.RenderedStrings -> WipPreDefinedSymbol -> Domain.PreDefinedSymbol
renderPreDefinedSymbol strings (WipPreDefinedSymbol field_name) =
  Domain.PreDefinedSymbol (renderLabel strings field_name)

data WipPreDefinedTerminatorSymbol
  = WipPreDefinedTerminatorSymbol
      { name :: !(WipLabel)
      }

renderPreDefinedTerminatorSymbol :: Span.RenderedStrings -> WipPreDefinedTerminatorSymbol -> Domain.PreDefinedTerminatorSymbol
renderPreDefinedTerminatorSymbol strings (WipPreDefinedTerminatorSymbol field_name) =
  Domain.PreDefinedTerminatorSymbol (renderLabel strings field_name)

data WipPreDefinedTextFont
  = WipPreDefinedTextFont
      { name :: !(WipLabel)
      }

renderPreDefinedTextFont :: Span.RenderedStrings -> WipPreDefinedTextFont -> Domain.PreDefinedTextFont
renderPreDefinedTextFont strings (WipPreDefinedTextFont field_name) =
  Domain.PreDefinedTextFont (renderLabel strings field_name)

type WipPrecisionQualifier = Domain.PrecisionQualifier
renderPrecisionQualifier :: Span.RenderedStrings -> WipPrecisionQualifier -> Domain.PrecisionQualifier
renderPrecisionQualifier _ value = value

data WipPresentationArea
  = WipPresentationArea
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderPresentationArea :: Span.RenderedStrings -> WipPresentationArea -> Domain.PresentationArea
renderPresentationArea strings (WipPresentationArea field_name field_items field_contextOfItems) =
  Domain.PresentationArea (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipPresentationLayerAssignment
  = WipPresentationLayerAssignment
      { name :: !(WipLabel)
      , description :: !(WipText)
      , assignedItems :: !(S.SmallArray (Domain.LayeredItem))
      }

renderPresentationLayerAssignment :: Span.RenderedStrings -> WipPresentationLayerAssignment -> Domain.PresentationLayerAssignment
renderPresentationLayerAssignment strings (WipPresentationLayerAssignment field_name field_description field_assignedItems) =
  Domain.PresentationLayerAssignment (renderLabel strings field_name) (renderText strings field_description) (field_assignedItems)

data WipPresentationRepresentation
  = WipPresentationRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderPresentationRepresentation :: Span.RenderedStrings -> WipPresentationRepresentation -> Domain.PresentationRepresentation
renderPresentationRepresentation strings (WipPresentationRepresentation field_name field_items field_contextOfItems) =
  Domain.PresentationRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipPresentationSet = Domain.PresentationSet
renderPresentationSet :: Span.RenderedStrings -> WipPresentationSet -> Domain.PresentationSet
renderPresentationSet _ value = value

type WipPresentationSize = Domain.PresentationSize
renderPresentationSize :: Span.RenderedStrings -> WipPresentationSize -> Domain.PresentationSize
renderPresentationSize _ value = value

type WipPresentationStyleAssignment = Domain.PresentationStyleAssignment
renderPresentationStyleAssignment :: Span.RenderedStrings -> WipPresentationStyleAssignment -> Domain.PresentationStyleAssignment
renderPresentationStyleAssignment _ value = value

type WipPresentationStyleByContext = Domain.PresentationStyleByContext
renderPresentationStyleByContext :: Span.RenderedStrings -> WipPresentationStyleByContext -> Domain.PresentationStyleByContext
renderPresentationStyleByContext _ value = value

data WipPresentationView
  = WipPresentationView
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.GeometricRepresentationContext))
      }

renderPresentationView :: Span.RenderedStrings -> WipPresentationView -> Domain.PresentationView
renderPresentationView strings (WipPresentationView field_name field_items field_contextOfItems) =
  Domain.PresentationView (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipPresentedItem = Domain.PresentedItem
renderPresentedItem :: Span.RenderedStrings -> WipPresentedItem -> Domain.PresentedItem
renderPresentedItem _ value = value

type WipPresentedItemRepresentation = Domain.PresentedItemRepresentation
renderPresentedItemRepresentation :: Span.RenderedStrings -> WipPresentedItemRepresentation -> Domain.PresentedItemRepresentation
renderPresentedItemRepresentation _ value = value

data WipPrismaticPair
  = WipPrismaticPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderPrismaticPair :: Span.RenderedStrings -> WipPrismaticPair -> Domain.PrismaticPair
renderPrismaticPair strings (WipPrismaticPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.PrismaticPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipPrismaticPairRange = Domain.PrismaticPairRange
renderPrismaticPairRange :: Span.RenderedStrings -> WipPrismaticPairRange -> Domain.PrismaticPairRange
renderPrismaticPairRange _ value = value

type WipPrismaticPairValue = Domain.PrismaticPairValue
renderPrismaticPairValue :: Span.RenderedStrings -> WipPrismaticPairValue -> Domain.PrismaticPairValue
renderPrismaticPairValue _ value = value

data WipProcessOperation
  = WipProcessOperation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , consequence :: !(WipText)
      , purpose :: !(WipText)
      }

renderProcessOperation :: Span.RenderedStrings -> WipProcessOperation -> Domain.ProcessOperation
renderProcessOperation strings (WipProcessOperation field_name field_description field_consequence field_purpose) =
  Domain.ProcessOperation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderText strings field_consequence) (renderText strings field_purpose)

data WipProcessPlan
  = WipProcessPlan
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderProcessPlan :: Span.RenderedStrings -> WipProcessPlan -> Domain.ProcessPlan
renderProcessPlan strings (WipProcessPlan field_name field_description field_chosenMethod) =
  Domain.ProcessPlan (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

data WipProcessProductAssociation
  = WipProcessProductAssociation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , definedProduct :: !(Domain.CharacterizedProductDefinition)
      , process :: !(M.Ref (Domain.ProductDefinitionProcess))
      }

renderProcessProductAssociation :: Span.RenderedStrings -> WipProcessProductAssociation -> Domain.ProcessProductAssociation
renderProcessProductAssociation strings (WipProcessProductAssociation field_name field_description field_definedProduct field_process) =
  Domain.ProcessProductAssociation (renderLabel strings field_name) (renderText strings field_description) (field_definedProduct) (field_process)

data WipProcessPropertyAssociation
  = WipProcessPropertyAssociation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , process :: !(M.Ref (Domain.PropertyProcess))
      , propertyOrShape :: !(Domain.PropertyOrShapeSelect)
      }

renderProcessPropertyAssociation :: Span.RenderedStrings -> WipProcessPropertyAssociation -> Domain.ProcessPropertyAssociation
renderProcessPropertyAssociation strings (WipProcessPropertyAssociation field_name field_description field_process field_propertyOrShape) =
  Domain.ProcessPropertyAssociation (renderLabel strings field_name) (renderText strings field_description) (field_process) (field_propertyOrShape)

data WipProduct
  = WipProduct
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , frameOfReference :: !(A.PrimArray (M.Ref (Domain.ProductContext)))
      }

renderProduct :: Span.RenderedStrings -> WipProduct -> Domain.Product
renderProduct strings (WipProduct field_id field_name field_description field_frameOfReference) =
  Domain.Product (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_frameOfReference)

data WipProductCategory
  = WipProductCategory
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderProductCategory :: Span.RenderedStrings -> WipProductCategory -> Domain.ProductCategory
renderProductCategory strings (WipProductCategory field_name field_description) =
  Domain.ProductCategory (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipProductCategoryRelationship
  = WipProductCategoryRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , category :: !(M.Ref (Domain.ProductCategory))
      , subCategory :: !(M.Ref (Domain.ProductCategory))
      }

renderProductCategoryRelationship :: Span.RenderedStrings -> WipProductCategoryRelationship -> Domain.ProductCategoryRelationship
renderProductCategoryRelationship strings (WipProductCategoryRelationship field_name field_description field_category field_subCategory) =
  Domain.ProductCategoryRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_category) (field_subCategory)

data WipProductClass
  = WipProductClass
      { id :: !(WipIdentifier)
      , productConceptName :: !(WipLabel)
      , productConceptDescription :: !(P.Maybe (WipText))
      , marketContext :: !(M.Ref (Domain.ProductConceptContext))
      , characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      }

renderProductClass :: Span.RenderedStrings -> WipProductClass -> Domain.ProductClass
renderProductClass strings (WipProductClass field_id field_productConceptName field_productConceptDescription field_marketContext field_characterizedObjectName field_characterizedObjectDescription) =
  Domain.ProductClass (renderIdentifier strings field_id) (renderLabel strings field_productConceptName) (case field_productConceptDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_marketContext) (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipProductConcept
  = WipProductConcept
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , marketContext :: !(M.Ref (Domain.ProductConceptContext))
      }

renderProductConcept :: Span.RenderedStrings -> WipProductConcept -> Domain.ProductConcept
renderProductConcept strings (WipProductConcept field_id field_name field_description field_marketContext) =
  Domain.ProductConcept (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_marketContext)

data WipProductConceptContext
  = WipProductConceptContext
      { name :: !(WipLabel)
      , frameOfReference :: !(M.Ref (Domain.ApplicationContext))
      , marketSegmentType :: !(WipLabel)
      }

renderProductConceptContext :: Span.RenderedStrings -> WipProductConceptContext -> Domain.ProductConceptContext
renderProductConceptContext strings (WipProductConceptContext field_name field_frameOfReference field_marketSegmentType) =
  Domain.ProductConceptContext (renderLabel strings field_name) (field_frameOfReference) (renderLabel strings field_marketSegmentType)

data WipProductConceptFeature
  = WipProductConceptFeature
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderProductConceptFeature :: Span.RenderedStrings -> WipProductConceptFeature -> Domain.ProductConceptFeature
renderProductConceptFeature strings (WipProductConceptFeature field_id field_name field_description) =
  Domain.ProductConceptFeature (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipProductConceptFeatureAssociation
  = WipProductConceptFeatureAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , concept :: !(M.Ref (Domain.ProductConcept))
      , feature :: !(M.Ref (Domain.ProductConceptFeature))
      }

renderProductConceptFeatureAssociation :: Span.RenderedStrings -> WipProductConceptFeatureAssociation -> Domain.ProductConceptFeatureAssociation
renderProductConceptFeatureAssociation strings (WipProductConceptFeatureAssociation field_name field_description field_concept field_feature) =
  Domain.ProductConceptFeatureAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_concept) (field_feature)

data WipProductConceptFeatureCategory
  = WipProductConceptFeatureCategory
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderProductConceptFeatureCategory :: Span.RenderedStrings -> WipProductConceptFeatureCategory -> Domain.ProductConceptFeatureCategory
renderProductConceptFeatureCategory strings (WipProductConceptFeatureCategory field_name field_description) =
  Domain.ProductConceptFeatureCategory (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipProductConceptFeatureCategoryUsage = Domain.ProductConceptFeatureCategoryUsage
renderProductConceptFeatureCategoryUsage :: Span.RenderedStrings -> WipProductConceptFeatureCategoryUsage -> Domain.ProductConceptFeatureCategoryUsage
renderProductConceptFeatureCategoryUsage _ value = value

data WipProductConceptRelationship
  = WipProductConceptRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductConcept :: !(M.Ref (Domain.ProductConcept))
      , relatedProductConcept :: !(M.Ref (Domain.ProductConcept))
      }

renderProductConceptRelationship :: Span.RenderedStrings -> WipProductConceptRelationship -> Domain.ProductConceptRelationship
renderProductConceptRelationship strings (WipProductConceptRelationship field_name field_description field_relatingProductConcept field_relatedProductConcept) =
  Domain.ProductConceptRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductConcept) (field_relatedProductConcept)

data WipProductContext
  = WipProductContext
      { name :: !(WipLabel)
      , frameOfReference :: !(M.Ref (Domain.ApplicationContext))
      , disciplineType :: !(WipLabel)
      }

renderProductContext :: Span.RenderedStrings -> WipProductContext -> Domain.ProductContext
renderProductContext strings (WipProductContext field_name field_frameOfReference field_disciplineType) =
  Domain.ProductContext (renderLabel strings field_name) (field_frameOfReference) (renderLabel strings field_disciplineType)

data WipProductDefinition
  = WipProductDefinition
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , formation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , frameOfReference :: !(M.Ref (Domain.ProductDefinitionContext))
      }

renderProductDefinition :: Span.RenderedStrings -> WipProductDefinition -> Domain.ProductDefinition
renderProductDefinition strings (WipProductDefinition field_id field_description field_formation field_frameOfReference) =
  Domain.ProductDefinition (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_formation) (field_frameOfReference)

data WipProductDefinitionContext
  = WipProductDefinitionContext
      { name :: !(WipLabel)
      , frameOfReference :: !(M.Ref (Domain.ApplicationContext))
      , lifeCycleStage :: !(WipLabel)
      }

renderProductDefinitionContext :: Span.RenderedStrings -> WipProductDefinitionContext -> Domain.ProductDefinitionContext
renderProductDefinitionContext strings (WipProductDefinitionContext field_name field_frameOfReference field_lifeCycleStage) =
  Domain.ProductDefinitionContext (renderLabel strings field_name) (field_frameOfReference) (renderLabel strings field_lifeCycleStage)

type WipProductDefinitionContextAssociation = Domain.ProductDefinitionContextAssociation
renderProductDefinitionContextAssociation :: Span.RenderedStrings -> WipProductDefinitionContextAssociation -> Domain.ProductDefinitionContextAssociation
renderProductDefinitionContextAssociation _ value = value

data WipProductDefinitionContextRole
  = WipProductDefinitionContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderProductDefinitionContextRole :: Span.RenderedStrings -> WipProductDefinitionContextRole -> Domain.ProductDefinitionContextRole
renderProductDefinitionContextRole strings (WipProductDefinitionContextRole field_name field_description) =
  Domain.ProductDefinitionContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipProductDefinitionEffectivity
  = WipProductDefinitionEffectivity
      { id :: !(WipIdentifier)
      , usage :: !(M.Ref (Domain.ProductDefinitionRelationship))
      }

renderProductDefinitionEffectivity :: Span.RenderedStrings -> WipProductDefinitionEffectivity -> Domain.ProductDefinitionEffectivity
renderProductDefinitionEffectivity strings (WipProductDefinitionEffectivity field_id field_usage) =
  Domain.ProductDefinitionEffectivity (renderIdentifier strings field_id) (field_usage)

data WipProductDefinitionFormation
  = WipProductDefinitionFormation
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , ofProduct :: !(M.Ref (Domain.Product))
      }

renderProductDefinitionFormation :: Span.RenderedStrings -> WipProductDefinitionFormation -> Domain.ProductDefinitionFormation
renderProductDefinitionFormation strings (WipProductDefinitionFormation field_id field_description field_ofProduct) =
  Domain.ProductDefinitionFormation (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofProduct)

data WipProductDefinitionFormationRelationship
  = WipProductDefinitionFormationRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinitionFormation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , relatedProductDefinitionFormation :: !(M.Ref (Domain.ProductDefinitionFormation))
      }

renderProductDefinitionFormationRelationship :: Span.RenderedStrings -> WipProductDefinitionFormationRelationship -> Domain.ProductDefinitionFormationRelationship
renderProductDefinitionFormationRelationship strings (WipProductDefinitionFormationRelationship field_id field_name field_description field_relatingProductDefinitionFormation field_relatedProductDefinitionFormation) =
  Domain.ProductDefinitionFormationRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinitionFormation) (field_relatedProductDefinitionFormation)

data WipProductDefinitionFormationWithSpecifiedSource
  = WipProductDefinitionFormationWithSpecifiedSource
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , ofProduct :: !(M.Ref (Domain.Product))
      , makeOrBuy :: !(Domain.Source)
      }

renderProductDefinitionFormationWithSpecifiedSource :: Span.RenderedStrings -> WipProductDefinitionFormationWithSpecifiedSource -> Domain.ProductDefinitionFormationWithSpecifiedSource
renderProductDefinitionFormationWithSpecifiedSource strings (WipProductDefinitionFormationWithSpecifiedSource field_id field_description field_ofProduct field_makeOrBuy) =
  Domain.ProductDefinitionFormationWithSpecifiedSource (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofProduct) (field_makeOrBuy)

data WipProductDefinitionOccurrenceRelationship
  = WipProductDefinitionOccurrenceRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , occurrence :: !(M.Ref (Domain.ProductDefinition))
      , occurrenceUsage :: !(M.Ref (Domain.AssemblyComponentUsage))
      }

renderProductDefinitionOccurrenceRelationship :: Span.RenderedStrings -> WipProductDefinitionOccurrenceRelationship -> Domain.ProductDefinitionOccurrenceRelationship
renderProductDefinitionOccurrenceRelationship strings (WipProductDefinitionOccurrenceRelationship field_name field_description field_occurrence field_occurrenceUsage) =
  Domain.ProductDefinitionOccurrenceRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_occurrence) (field_occurrenceUsage)

data WipProductDefinitionProcess
  = WipProductDefinitionProcess
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      , identification :: !(WipIdentifier)
      }

renderProductDefinitionProcess :: Span.RenderedStrings -> WipProductDefinitionProcess -> Domain.ProductDefinitionProcess
renderProductDefinitionProcess strings (WipProductDefinitionProcess field_name field_description field_chosenMethod field_identification) =
  Domain.ProductDefinitionProcess (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod) (renderIdentifier strings field_identification)

data WipProductDefinitionRelationship
  = WipProductDefinitionRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      }

renderProductDefinitionRelationship :: Span.RenderedStrings -> WipProductDefinitionRelationship -> Domain.ProductDefinitionRelationship
renderProductDefinitionRelationship strings (WipProductDefinitionRelationship field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition) =
  Domain.ProductDefinitionRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition)

data WipProductDefinitionResource
  = WipProductDefinitionResource
      { name :: !(WipLabel)
      , actionResourceDescription :: !(P.Maybe (WipText))
      , usage :: !(S.SmallArray (Domain.SupportedItem))
      , kind :: !(M.Ref (Domain.ActionResourceType))
      , id :: !(WipIdentifier)
      , productDefinitionDescription :: !(P.Maybe (WipText))
      , formation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , frameOfReference :: !(M.Ref (Domain.ProductDefinitionContext))
      }

renderProductDefinitionResource :: Span.RenderedStrings -> WipProductDefinitionResource -> Domain.ProductDefinitionResource
renderProductDefinitionResource strings (WipProductDefinitionResource field_name field_actionResourceDescription field_usage field_kind field_id field_productDefinitionDescription field_formation field_frameOfReference) =
  Domain.ProductDefinitionResource (renderLabel strings field_name) (case field_actionResourceDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_usage) (field_kind) (renderIdentifier strings field_id) (case field_productDefinitionDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_formation) (field_frameOfReference)

data WipProductDefinitionShape
  = WipProductDefinitionShape
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      }

renderProductDefinitionShape :: Span.RenderedStrings -> WipProductDefinitionShape -> Domain.ProductDefinitionShape
renderProductDefinitionShape strings (WipProductDefinitionShape field_name field_description field_definition) =
  Domain.ProductDefinitionShape (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition)

data WipProductDefinitionSubstitute
  = WipProductDefinitionSubstitute
      { description :: !(P.Maybe (WipText))
      , contextRelationship :: !(M.Ref (Domain.ProductDefinitionRelationship))
      , substituteDefinition :: !(M.Ref (Domain.ProductDefinition))
      }

renderProductDefinitionSubstitute :: Span.RenderedStrings -> WipProductDefinitionSubstitute -> Domain.ProductDefinitionSubstitute
renderProductDefinitionSubstitute strings (WipProductDefinitionSubstitute field_description field_contextRelationship field_substituteDefinition) =
  Domain.ProductDefinitionSubstitute (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_contextRelationship) (field_substituteDefinition)

data WipProductDefinitionUsage
  = WipProductDefinitionUsage
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      }

renderProductDefinitionUsage :: Span.RenderedStrings -> WipProductDefinitionUsage -> Domain.ProductDefinitionUsage
renderProductDefinitionUsage strings (WipProductDefinitionUsage field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition) =
  Domain.ProductDefinitionUsage (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition)

data WipProductDefinitionWithAssociatedDocuments
  = WipProductDefinitionWithAssociatedDocuments
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , formation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , frameOfReference :: !(M.Ref (Domain.ProductDefinitionContext))
      , documentationIds :: !(A.PrimArray (M.Ref (Domain.Document)))
      }

renderProductDefinitionWithAssociatedDocuments :: Span.RenderedStrings -> WipProductDefinitionWithAssociatedDocuments -> Domain.ProductDefinitionWithAssociatedDocuments
renderProductDefinitionWithAssociatedDocuments strings (WipProductDefinitionWithAssociatedDocuments field_id field_description field_formation field_frameOfReference field_documentationIds) =
  Domain.ProductDefinitionWithAssociatedDocuments (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_formation) (field_frameOfReference) (field_documentationIds)

data WipProductIdentification
  = WipProductIdentification
      { id :: !(WipIdentifier)
      , configurationItemName :: !(WipLabel)
      , configurationItemDescription :: !(P.Maybe (WipText))
      , itemConcept :: !(M.Ref (Domain.ProductConcept))
      , purpose :: !(P.Maybe (WipLabel))
      , characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      }

renderProductIdentification :: Span.RenderedStrings -> WipProductIdentification -> Domain.ProductIdentification
renderProductIdentification strings (WipProductIdentification field_id field_configurationItemName field_configurationItemDescription field_itemConcept field_purpose field_characterizedObjectName field_characterizedObjectDescription) =
  Domain.ProductIdentification (renderIdentifier strings field_id) (renderLabel strings field_configurationItemName) (case field_configurationItemDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConcept) (case field_purpose of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipProductProcessPlan
  = WipProductProcessPlan
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      , identification :: !(WipIdentifier)
      }

renderProductProcessPlan :: Span.RenderedStrings -> WipProductProcessPlan -> Domain.ProductProcessPlan
renderProductProcessPlan strings (WipProductProcessPlan field_name field_description field_chosenMethod field_identification) =
  Domain.ProductProcessPlan (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod) (renderIdentifier strings field_identification)

data WipProductRelatedProductCategory
  = WipProductRelatedProductCategory
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , products :: !(A.PrimArray (M.Ref (Domain.Product)))
      }

renderProductRelatedProductCategory :: Span.RenderedStrings -> WipProductRelatedProductCategory -> Domain.ProductRelatedProductCategory
renderProductRelatedProductCategory strings (WipProductRelatedProductCategory field_name field_description field_products) =
  Domain.ProductRelatedProductCategory (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_products)

data WipProductSpecification
  = WipProductSpecification
      { id :: !(WipIdentifier)
      , configurationItemName :: !(WipLabel)
      , configurationItemDescription :: !(P.Maybe (WipText))
      , itemConcept :: !(M.Ref (Domain.ProductConcept))
      , purpose :: !(P.Maybe (WipLabel))
      , characterizedObjectName :: !(WipLabel)
      , characterizedObjectDescription :: !(P.Maybe (WipText))
      , itemConceptFeature :: !(A.PrimArray (M.Ref (Domain.ProductConceptFeatureAssociation)))
      }

renderProductSpecification :: Span.RenderedStrings -> WipProductSpecification -> Domain.ProductSpecification
renderProductSpecification strings (WipProductSpecification field_id field_configurationItemName field_configurationItemDescription field_itemConcept field_purpose field_characterizedObjectName field_characterizedObjectDescription field_itemConceptFeature) =
  Domain.ProductSpecification (renderIdentifier strings field_id) (renderLabel strings field_configurationItemName) (case field_configurationItemDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConcept) (case field_purpose of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (renderLabel strings field_characterizedObjectName) (case field_characterizedObjectDescription of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConceptFeature)

type WipProjectedZoneDefinition = Domain.ProjectedZoneDefinition
renderProjectedZoneDefinition :: Span.RenderedStrings -> WipProjectedZoneDefinition -> Domain.ProjectedZoneDefinition
renderProjectedZoneDefinition _ value = value

data WipProjectionCurve
  = WipProjectionCurve
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.Curve))
      }

renderProjectionCurve :: Span.RenderedStrings -> WipProjectionCurve -> Domain.ProjectionCurve
renderProjectionCurve strings (WipProjectionCurve field_name field_styles field_item) =
  Domain.ProjectionCurve (renderLabel strings field_name) (field_styles) (field_item)

data WipProjectionDirectedCallout
  = WipProjectionDirectedCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderProjectionDirectedCallout :: Span.RenderedStrings -> WipProjectionDirectedCallout -> Domain.ProjectionDirectedCallout
renderProjectionDirectedCallout strings (WipProjectionDirectedCallout field_name field_contents) =
  Domain.ProjectionDirectedCallout (renderLabel strings field_name) (field_contents)

data WipPromissoryUsageOccurrence
  = WipPromissoryUsageOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , referenceDesignator :: !(P.Maybe (WipIdentifier))
      }

renderPromissoryUsageOccurrence :: Span.RenderedStrings -> WipPromissoryUsageOccurrence -> Domain.PromissoryUsageOccurrence
renderPromissoryUsageOccurrence strings (WipPromissoryUsageOccurrence field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_referenceDesignator) =
  Domain.PromissoryUsageOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipPropertyDefinition
  = WipPropertyDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      }

renderPropertyDefinition :: Span.RenderedStrings -> WipPropertyDefinition -> Domain.PropertyDefinition
renderPropertyDefinition strings (WipPropertyDefinition field_name field_description field_definition) =
  Domain.PropertyDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition)

data WipPropertyDefinitionRelationship
  = WipPropertyDefinitionRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingPropertyDefinition :: !(M.Ref (Domain.PropertyDefinition))
      , relatedPropertyDefinition :: !(M.Ref (Domain.PropertyDefinition))
      }

renderPropertyDefinitionRelationship :: Span.RenderedStrings -> WipPropertyDefinitionRelationship -> Domain.PropertyDefinitionRelationship
renderPropertyDefinitionRelationship strings (WipPropertyDefinitionRelationship field_name field_description field_relatingPropertyDefinition field_relatedPropertyDefinition) =
  Domain.PropertyDefinitionRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingPropertyDefinition) (field_relatedPropertyDefinition)

type WipPropertyDefinitionRepresentation = Domain.PropertyDefinitionRepresentation
renderPropertyDefinitionRepresentation :: Span.RenderedStrings -> WipPropertyDefinitionRepresentation -> Domain.PropertyDefinitionRepresentation
renderPropertyDefinitionRepresentation _ value = value

data WipPropertyProcess
  = WipPropertyProcess
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      , identification :: !(WipIdentifier)
      }

renderPropertyProcess :: Span.RenderedStrings -> WipPropertyProcess -> Domain.PropertyProcess
renderPropertyProcess strings (WipPropertyProcess field_name field_description field_chosenMethod field_identification) =
  Domain.PropertyProcess (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod) (renderIdentifier strings field_identification)

data WipQualifiedRepresentationItem
  = WipQualifiedRepresentationItem
      { name :: !(WipLabel)
      , qualifiers :: !(S.SmallArray (Domain.ValueQualifier))
      }

renderQualifiedRepresentationItem :: Span.RenderedStrings -> WipQualifiedRepresentationItem -> Domain.QualifiedRepresentationItem
renderQualifiedRepresentationItem strings (WipQualifiedRepresentationItem field_name field_qualifiers) =
  Domain.QualifiedRepresentationItem (renderLabel strings field_name) (field_qualifiers)

data WipQualitativeUncertainty
  = WipQualitativeUncertainty
      { measureName :: !(WipLabel)
      , description :: !(WipText)
      , uncertaintyValue :: !(WipText)
      }

renderQualitativeUncertainty :: Span.RenderedStrings -> WipQualitativeUncertainty -> Domain.QualitativeUncertainty
renderQualitativeUncertainty strings (WipQualitativeUncertainty field_measureName field_description field_uncertaintyValue) =
  Domain.QualitativeUncertainty (renderLabel strings field_measureName) (renderText strings field_description) (renderText strings field_uncertaintyValue)

data WipQuantifiedAssemblyComponentUsage
  = WipQuantifiedAssemblyComponentUsage
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , referenceDesignator :: !(P.Maybe (WipIdentifier))
      , quantity :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderQuantifiedAssemblyComponentUsage :: Span.RenderedStrings -> WipQuantifiedAssemblyComponentUsage -> Domain.QuantifiedAssemblyComponentUsage
renderQuantifiedAssemblyComponentUsage strings (WipQuantifiedAssemblyComponentUsage field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_referenceDesignator field_quantity) =
  Domain.QuantifiedAssemblyComponentUsage (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) }) (field_quantity)

data WipQuasiUniformCurve
  = WipQuasiUniformCurve
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderQuasiUniformCurve :: Span.RenderedStrings -> WipQuasiUniformCurve -> Domain.QuasiUniformCurve
renderQuasiUniformCurve strings (WipQuasiUniformCurve field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect) =
  Domain.QuasiUniformCurve (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect)

data WipQuasiUniformSurface
  = WipQuasiUniformSurface
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderQuasiUniformSurface :: Span.RenderedStrings -> WipQuasiUniformSurface -> Domain.QuasiUniformSurface
renderQuasiUniformSurface strings (WipQuasiUniformSurface field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect) =
  Domain.QuasiUniformSurface (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect)

data WipRackAndPinionPair
  = WipRackAndPinionPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , pinionRadius :: !(Domain.LengthMeasure)
      }

renderRackAndPinionPair :: Span.RenderedStrings -> WipRackAndPinionPair -> Domain.RackAndPinionPair
renderRackAndPinionPair strings (WipRackAndPinionPair field_name field_description field_transformItem1 field_transformItem2 field_joint field_pinionRadius) =
  Domain.RackAndPinionPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_pinionRadius)

type WipRackAndPinionPairRange = Domain.RackAndPinionPairRange
renderRackAndPinionPairRange :: Span.RenderedStrings -> WipRackAndPinionPairRange -> Domain.RackAndPinionPairRange
renderRackAndPinionPairRange _ value = value

type WipRackAndPinionPairValue = Domain.RackAndPinionPairValue
renderRackAndPinionPairValue :: Span.RenderedStrings -> WipRackAndPinionPairValue -> Domain.RackAndPinionPairValue
renderRackAndPinionPairValue _ value = value

data WipRadiusDimension
  = WipRadiusDimension
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderRadiusDimension :: Span.RenderedStrings -> WipRadiusDimension -> Domain.RadiusDimension
renderRadiusDimension strings (WipRadiusDimension field_name field_contents) =
  Domain.RadiusDimension (renderLabel strings field_name) (field_contents)

data WipRatioMeasureWithUnit
  = WipRatioMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderRatioMeasureWithUnit :: Span.RenderedStrings -> WipRatioMeasureWithUnit -> Domain.RatioMeasureWithUnit
renderRatioMeasureWithUnit strings (WipRatioMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.RatioMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipRatioUnit = Domain.RatioUnit
renderRatioUnit :: Span.RenderedStrings -> WipRatioUnit -> Domain.RatioUnit
renderRatioUnit _ value = value

data WipRationalBSplineCurve
  = WipRationalBSplineCurve
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      , weightsData :: !(A.PrimArray (P.Double))
      }

renderRationalBSplineCurve :: Span.RenderedStrings -> WipRationalBSplineCurve -> Domain.RationalBSplineCurve
renderRationalBSplineCurve strings (WipRationalBSplineCurve field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect field_weightsData) =
  Domain.RationalBSplineCurve (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect) (field_weightsData)

data WipRationalBSplineSurface
  = WipRationalBSplineSurface
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      , weightsData :: !(S.SmallArray (A.PrimArray (P.Double)))
      }

renderRationalBSplineSurface :: Span.RenderedStrings -> WipRationalBSplineSurface -> Domain.RationalBSplineSurface
renderRationalBSplineSurface strings (WipRationalBSplineSurface field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect field_weightsData) =
  Domain.RationalBSplineSurface (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect) (field_weightsData)

type WipRealDefinedFunction = Domain.RealDefinedFunction
renderRealDefinedFunction :: Span.RenderedStrings -> WipRealDefinedFunction -> Domain.RealDefinedFunction
renderRealDefinedFunction _ value = value

type WipRealLiteral = Domain.RealLiteral
renderRealLiteral :: Span.RenderedStrings -> WipRealLiteral -> Domain.RealLiteral
renderRealLiteral _ value = value

type WipRealNumericVariable = Domain.RealNumericVariable
renderRealNumericVariable :: Span.RenderedStrings -> WipRealNumericVariable -> Domain.RealNumericVariable
renderRealNumericVariable _ value = value

data WipRectangularClosedProfile
  = WipRectangularClosedProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderRectangularClosedProfile :: Span.RenderedStrings -> WipRectangularClosedProfile -> Domain.RectangularClosedProfile
renderRectangularClosedProfile strings (WipRectangularClosedProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.RectangularClosedProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipRectangularCompositeSurface
  = WipRectangularCompositeSurface
      { name :: !(WipLabel)
      , segments :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.SurfacePatch))))
      }

renderRectangularCompositeSurface :: Span.RenderedStrings -> WipRectangularCompositeSurface -> Domain.RectangularCompositeSurface
renderRectangularCompositeSurface strings (WipRectangularCompositeSurface field_name field_segments) =
  Domain.RectangularCompositeSurface (renderLabel strings field_name) (field_segments)

data WipRectangularPattern
  = WipRectangularPattern
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderRectangularPattern :: Span.RenderedStrings -> WipRectangularPattern -> Domain.RectangularPattern
renderRectangularPattern strings (WipRectangularPattern field_name field_description) =
  Domain.RectangularPattern (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipRectangularTrimmedSurface
  = WipRectangularTrimmedSurface
      { name :: !(WipLabel)
      , basisSurface :: !(M.Ref (Domain.Surface))
      , u1 :: !(Domain.ParameterValue)
      , u2 :: !(Domain.ParameterValue)
      , v1 :: !(Domain.ParameterValue)
      , v2 :: !(Domain.ParameterValue)
      , usense :: !(P.Bool)
      , vsense :: !(P.Bool)
      }

renderRectangularTrimmedSurface :: Span.RenderedStrings -> WipRectangularTrimmedSurface -> Domain.RectangularTrimmedSurface
renderRectangularTrimmedSurface strings (WipRectangularTrimmedSurface field_name field_basisSurface field_u1 field_u2 field_v1 field_v2 field_usense field_vsense) =
  Domain.RectangularTrimmedSurface (renderLabel strings field_name) (field_basisSurface) (field_u1) (field_u2) (field_v1) (field_v2) (field_usense) (field_vsense)

type WipReferencedModifiedDatum = Domain.ReferencedModifiedDatum
renderReferencedModifiedDatum :: Span.RenderedStrings -> WipReferencedModifiedDatum -> Domain.ReferencedModifiedDatum
renderReferencedModifiedDatum _ value = value

data WipRelativeEventOccurrence
  = WipRelativeEventOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , baseEvent :: !(M.Ref (Domain.EventOccurrence))
      , offset :: !(M.Ref (Domain.TimeMeasureWithUnit))
      }

renderRelativeEventOccurrence :: Span.RenderedStrings -> WipRelativeEventOccurrence -> Domain.RelativeEventOccurrence
renderRelativeEventOccurrence strings (WipRelativeEventOccurrence field_id field_name field_description field_baseEvent field_offset) =
  Domain.RelativeEventOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_baseEvent) (field_offset)

data WipRepItemGroup
  = WipRepItemGroup
      { groupName :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , representationItemName :: !(WipLabel)
      }

renderRepItemGroup :: Span.RenderedStrings -> WipRepItemGroup -> Domain.RepItemGroup
renderRepItemGroup strings (WipRepItemGroup field_groupName field_description field_representationItemName) =
  Domain.RepItemGroup (renderLabel strings field_groupName) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderLabel strings field_representationItemName)

type WipReparametrisedCompositeCurveSegment = Domain.ReparametrisedCompositeCurveSegment
renderReparametrisedCompositeCurveSegment :: Span.RenderedStrings -> WipReparametrisedCompositeCurveSegment -> Domain.ReparametrisedCompositeCurveSegment
renderReparametrisedCompositeCurveSegment _ value = value

data WipReplicateFeature
  = WipReplicateFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderReplicateFeature :: Span.RenderedStrings -> WipReplicateFeature -> Domain.ReplicateFeature
renderReplicateFeature strings (WipReplicateFeature field_name field_description) =
  Domain.ReplicateFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipRepresentation
  = WipRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderRepresentation :: Span.RenderedStrings -> WipRepresentation -> Domain.Representation
renderRepresentation strings (WipRepresentation field_name field_items field_contextOfItems) =
  Domain.Representation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipRepresentationContext
  = WipRepresentationContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      }

renderRepresentationContext :: Span.RenderedStrings -> WipRepresentationContext -> Domain.RepresentationContext
renderRepresentationContext strings (WipRepresentationContext field_contextIdentifier field_contextType) =
  Domain.RepresentationContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType)

data WipRepresentationItem
  = WipRepresentationItem
      { name :: !(WipLabel)
      }

renderRepresentationItem :: Span.RenderedStrings -> WipRepresentationItem -> Domain.RepresentationItem
renderRepresentationItem strings (WipRepresentationItem field_name) =
  Domain.RepresentationItem (renderLabel strings field_name)

type WipRepresentationMap = Domain.RepresentationMap
renderRepresentationMap :: Span.RenderedStrings -> WipRepresentationMap -> Domain.RepresentationMap
renderRepresentationMap _ value = value

data WipRepresentationRelationship
  = WipRepresentationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(M.Ref (Domain.Representation))
      }

renderRepresentationRelationship :: Span.RenderedStrings -> WipRepresentationRelationship -> Domain.RepresentationRelationship
renderRepresentationRelationship strings (WipRepresentationRelationship field_name field_description field_rep1 field_rep2) =
  Domain.RepresentationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2)

data WipRepresentationRelationshipWithTransformation
  = WipRepresentationRelationshipWithTransformation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(M.Ref (Domain.Representation))
      , transformationOperator :: !(Domain.Transformation)
      }

renderRepresentationRelationshipWithTransformation :: Span.RenderedStrings -> WipRepresentationRelationshipWithTransformation -> Domain.RepresentationRelationshipWithTransformation
renderRepresentationRelationshipWithTransformation strings (WipRepresentationRelationshipWithTransformation field_name field_description field_rep1 field_rep2 field_transformationOperator) =
  Domain.RepresentationRelationshipWithTransformation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2) (field_transformationOperator)

data WipRequirementForActionResource
  = WipRequirementForActionResource
      { name :: !(WipLabel)
      , description :: !(WipText)
      , kind :: !(M.Ref (Domain.ResourceRequirementType))
      , operations :: !(S.SmallArray (Domain.CharacterizedActionDefinition))
      , resources :: !(A.PrimArray (M.Ref (Domain.ActionResource)))
      }

renderRequirementForActionResource :: Span.RenderedStrings -> WipRequirementForActionResource -> Domain.RequirementForActionResource
renderRequirementForActionResource strings (WipRequirementForActionResource field_name field_description field_kind field_operations field_resources) =
  Domain.RequirementForActionResource (renderLabel strings field_name) (renderText strings field_description) (field_kind) (field_operations) (field_resources)

data WipResourceProperty
  = WipResourceProperty
      { name :: !(WipLabel)
      , description :: !(WipText)
      , resource :: !(Domain.CharacterizedResourceDefinition)
      }

renderResourceProperty :: Span.RenderedStrings -> WipResourceProperty -> Domain.ResourceProperty
renderResourceProperty strings (WipResourceProperty field_name field_description field_resource) =
  Domain.ResourceProperty (renderLabel strings field_name) (renderText strings field_description) (field_resource)

data WipResourcePropertyRepresentation
  = WipResourcePropertyRepresentation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , property :: !(M.Ref (Domain.ResourceProperty))
      , representation :: !(M.Ref (Domain.Representation))
      }

renderResourcePropertyRepresentation :: Span.RenderedStrings -> WipResourcePropertyRepresentation -> Domain.ResourcePropertyRepresentation
renderResourcePropertyRepresentation strings (WipResourcePropertyRepresentation field_name field_description field_property field_representation) =
  Domain.ResourcePropertyRepresentation (renderLabel strings field_name) (renderText strings field_description) (field_property) (field_representation)

data WipResourceRequirementType
  = WipResourceRequirementType
      { name :: !(WipLabel)
      , description :: !(WipText)
      }

renderResourceRequirementType :: Span.RenderedStrings -> WipResourceRequirementType -> Domain.ResourceRequirementType
renderResourceRequirementType strings (WipResourceRequirementType field_name field_description) =
  Domain.ResourceRequirementType (renderLabel strings field_name) (renderText strings field_description)

data WipResultingPath
  = WipResultingPath
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.FoundedKinematicPath))
      , rep2 :: !(M.Ref (Domain.KinematicLinkRepresentation))
      , relatedFrame :: !(Domain.RigidPlacement)
      , controllingJoints :: !(A.PrimArray (M.Ref (Domain.KinematicJoint)))
      }

renderResultingPath :: Span.RenderedStrings -> WipResultingPath -> Domain.ResultingPath
renderResultingPath strings (WipResultingPath field_name field_description field_rep1 field_rep2 field_relatedFrame field_controllingJoints) =
  Domain.ResultingPath (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2) (field_relatedFrame) (field_controllingJoints)

data WipRetention
  = WipRetention
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderRetention :: Span.RenderedStrings -> WipRetention -> Domain.Retention
renderRetention strings (WipRetention field_name field_description field_chosenMethod) =
  Domain.Retention (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

data WipRevolutePair
  = WipRevolutePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderRevolutePair :: Span.RenderedStrings -> WipRevolutePair -> Domain.RevolutePair
renderRevolutePair strings (WipRevolutePair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.RevolutePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipRevolutePairRange = Domain.RevolutePairRange
renderRevolutePairRange :: Span.RenderedStrings -> WipRevolutePairRange -> Domain.RevolutePairRange
renderRevolutePairRange _ value = value

type WipRevolutePairValue = Domain.RevolutePairValue
renderRevolutePairValue :: Span.RenderedStrings -> WipRevolutePairValue -> Domain.RevolutePairValue
renderRevolutePairValue _ value = value

data WipRevolvedAreaSolid
  = WipRevolvedAreaSolid
      { name :: !(WipLabel)
      , sweptArea :: !(M.Ref (Domain.CurveBoundedSurface))
      , axis :: !(M.Ref (Domain.Axis1Placement))
      , angle :: !(Domain.PlaneAngleMeasure)
      }

renderRevolvedAreaSolid :: Span.RenderedStrings -> WipRevolvedAreaSolid -> Domain.RevolvedAreaSolid
renderRevolvedAreaSolid strings (WipRevolvedAreaSolid field_name field_sweptArea field_axis field_angle) =
  Domain.RevolvedAreaSolid (renderLabel strings field_name) (field_sweptArea) (field_axis) (field_angle)

data WipRevolvedFaceSolid
  = WipRevolvedFaceSolid
      { name :: !(WipLabel)
      , sweptFace :: !(M.Ref (Domain.FaceSurface))
      , axis :: !(M.Ref (Domain.Axis1Placement))
      , angle :: !(Domain.PlaneAngleMeasure)
      }

renderRevolvedFaceSolid :: Span.RenderedStrings -> WipRevolvedFaceSolid -> Domain.RevolvedFaceSolid
renderRevolvedFaceSolid strings (WipRevolvedFaceSolid field_name field_sweptFace field_axis field_angle) =
  Domain.RevolvedFaceSolid (renderLabel strings field_name) (field_sweptFace) (field_axis) (field_angle)

data WipRib
  = WipRib
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderRib :: Span.RenderedStrings -> WipRib -> Domain.Rib
renderRib strings (WipRib field_name field_description) =
  Domain.Rib (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipRightAngularWedge
  = WipRightAngularWedge
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , x :: !(Domain.PositiveLengthMeasure)
      , y :: !(Domain.PositiveLengthMeasure)
      , z :: !(Domain.PositiveLengthMeasure)
      , ltx :: !(Domain.LengthMeasure)
      }

renderRightAngularWedge :: Span.RenderedStrings -> WipRightAngularWedge -> Domain.RightAngularWedge
renderRightAngularWedge strings (WipRightAngularWedge field_name field_position field_x field_y field_z field_ltx) =
  Domain.RightAngularWedge (renderLabel strings field_name) (field_position) (field_x) (field_y) (field_z) (field_ltx)

data WipRightCircularCone
  = WipRightCircularCone
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis1Placement))
      , height :: !(Domain.PositiveLengthMeasure)
      , radius :: !(Domain.LengthMeasure)
      , semiAngle :: !(Domain.PlaneAngleMeasure)
      }

renderRightCircularCone :: Span.RenderedStrings -> WipRightCircularCone -> Domain.RightCircularCone
renderRightCircularCone strings (WipRightCircularCone field_name field_position field_height field_radius field_semiAngle) =
  Domain.RightCircularCone (renderLabel strings field_name) (field_position) (field_height) (field_radius) (field_semiAngle)

data WipRightCircularCylinder
  = WipRightCircularCylinder
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis1Placement))
      , height :: !(Domain.PositiveLengthMeasure)
      , radius :: !(Domain.PositiveLengthMeasure)
      }

renderRightCircularCylinder :: Span.RenderedStrings -> WipRightCircularCylinder -> Domain.RightCircularCylinder
renderRightCircularCylinder strings (WipRightCircularCylinder field_name field_position field_height field_radius) =
  Domain.RightCircularCylinder (renderLabel strings field_name) (field_position) (field_height) (field_radius)

type WipRoleAssociation = Domain.RoleAssociation
renderRoleAssociation :: Span.RenderedStrings -> WipRoleAssociation -> Domain.RoleAssociation
renderRoleAssociation _ value = value

data WipRollingCurvePair
  = WipRollingCurvePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , curve1 :: !(M.Ref (Domain.Curve))
      , curve2 :: !(M.Ref (Domain.Curve))
      , orientation :: !(P.Bool)
      }

renderRollingCurvePair :: Span.RenderedStrings -> WipRollingCurvePair -> Domain.RollingCurvePair
renderRollingCurvePair strings (WipRollingCurvePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_curve1 field_curve2 field_orientation) =
  Domain.RollingCurvePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_curve1) (field_curve2) (field_orientation)

type WipRollingCurvePairValue = Domain.RollingCurvePairValue
renderRollingCurvePairValue :: Span.RenderedStrings -> WipRollingCurvePairValue -> Domain.RollingCurvePairValue
renderRollingCurvePairValue _ value = value

data WipRollingSurfacePair
  = WipRollingSurfacePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , surface1 :: !(M.Ref (Domain.Surface))
      , surface2 :: !(M.Ref (Domain.Surface))
      , orientation :: !(P.Bool)
      }

renderRollingSurfacePair :: Span.RenderedStrings -> WipRollingSurfacePair -> Domain.RollingSurfacePair
renderRollingSurfacePair strings (WipRollingSurfacePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_surface1 field_surface2 field_orientation) =
  Domain.RollingSurfacePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_surface1) (field_surface2) (field_orientation)

type WipRollingSurfacePairValue = Domain.RollingSurfacePairValue
renderRollingSurfacePairValue :: Span.RenderedStrings -> WipRollingSurfacePairValue -> Domain.RollingSurfacePairValue
renderRollingSurfacePairValue _ value = value

type WipRotationAboutDirection = Domain.RotationAboutDirection
renderRotationAboutDirection :: Span.RenderedStrings -> WipRotationAboutDirection -> Domain.RotationAboutDirection
renderRotationAboutDirection _ value = value

data WipRoundHole
  = WipRoundHole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderRoundHole :: Span.RenderedStrings -> WipRoundHole -> Domain.RoundHole
renderRoundHole strings (WipRoundHole field_name field_description) =
  Domain.RoundHole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipRoundedUProfile
  = WipRoundedUProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderRoundedUProfile :: Span.RenderedStrings -> WipRoundedUProfile -> Domain.RoundedUProfile
renderRoundedUProfile strings (WipRoundedUProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.RoundedUProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipRoundnessTolerance
  = WipRoundnessTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderRoundnessTolerance :: Span.RenderedStrings -> WipRoundnessTolerance -> Domain.RoundnessTolerance
renderRoundnessTolerance strings (WipRoundnessTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.RoundnessTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

data WipRuledSurfaceSweptAreaSolid
  = WipRuledSurfaceSweptAreaSolid
      { name :: !(WipLabel)
      , sweptArea :: !(M.Ref (Domain.CurveBoundedSurface))
      , directrix :: !(M.Ref (Domain.Curve))
      , startParam :: !(P.Double)
      , endParam :: !(P.Double)
      , referenceSurface :: !(M.Ref (Domain.Surface))
      }

renderRuledSurfaceSweptAreaSolid :: Span.RenderedStrings -> WipRuledSurfaceSweptAreaSolid -> Domain.RuledSurfaceSweptAreaSolid
renderRuledSurfaceSweptAreaSolid strings (WipRuledSurfaceSweptAreaSolid field_name field_sweptArea field_directrix field_startParam field_endParam field_referenceSurface) =
  Domain.RuledSurfaceSweptAreaSolid (renderLabel strings field_name) (field_sweptArea) (field_directrix) (field_startParam) (field_endParam) (field_referenceSurface)

type WipRunoutZoneDefinition = Domain.RunoutZoneDefinition
renderRunoutZoneDefinition :: Span.RenderedStrings -> WipRunoutZoneDefinition -> Domain.RunoutZoneDefinition
renderRunoutZoneDefinition _ value = value

type WipRunoutZoneOrientation = Domain.RunoutZoneOrientation
renderRunoutZoneOrientation :: Span.RenderedStrings -> WipRunoutZoneOrientation -> Domain.RunoutZoneOrientation
renderRunoutZoneOrientation _ value = value

type WipRunoutZoneOrientationReferenceDirection = Domain.RunoutZoneOrientationReferenceDirection
renderRunoutZoneOrientationReferenceDirection :: Span.RenderedStrings -> WipRunoutZoneOrientationReferenceDirection -> Domain.RunoutZoneOrientationReferenceDirection
renderRunoutZoneOrientationReferenceDirection _ value = value

data WipScrewPair
  = WipScrewPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , pitch :: !(Domain.LengthMeasure)
      }

renderScrewPair :: Span.RenderedStrings -> WipScrewPair -> Domain.ScrewPair
renderScrewPair strings (WipScrewPair field_name field_description field_transformItem1 field_transformItem2 field_joint field_pitch) =
  Domain.ScrewPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_pitch)

type WipScrewPairRange = Domain.ScrewPairRange
renderScrewPairRange :: Span.RenderedStrings -> WipScrewPairRange -> Domain.ScrewPairRange
renderScrewPairRange _ value = value

type WipScrewPairValue = Domain.ScrewPairValue
renderScrewPairValue :: Span.RenderedStrings -> WipScrewPairValue -> Domain.ScrewPairValue
renderScrewPairValue _ value = value

data WipSeamCurve
  = WipSeamCurve
      { name :: !(WipLabel)
      , curve3D :: !(M.Ref (Domain.Curve))
      , associatedGeometry :: !(S.SmallArray (Domain.PcurveOrSurface))
      , masterRepresentation :: !(Domain.PreferredSurfaceCurveRepresentation)
      }

renderSeamCurve :: Span.RenderedStrings -> WipSeamCurve -> Domain.SeamCurve
renderSeamCurve strings (WipSeamCurve field_name field_curve3D field_associatedGeometry field_masterRepresentation) =
  Domain.SeamCurve (renderLabel strings field_name) (field_curve3D) (field_associatedGeometry) (field_masterRepresentation)

data WipSeamEdge
  = WipSeamEdge
      { name :: !(WipLabel)
      , edgeElement :: !(M.Ref (Domain.Edge))
      , orientation :: !(P.Bool)
      , pcurveReference :: !(M.Ref (Domain.Pcurve))
      }

renderSeamEdge :: Span.RenderedStrings -> WipSeamEdge -> Domain.SeamEdge
renderSeamEdge strings (WipSeamEdge field_name field_edgeElement field_orientation field_pcurveReference) =
  Domain.SeamEdge (renderLabel strings field_name) (field_edgeElement) (field_orientation) (field_pcurveReference)

data WipSecurityClassification
  = WipSecurityClassification
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , securityLevel :: !(M.Ref (Domain.SecurityClassificationLevel))
      }

renderSecurityClassification :: Span.RenderedStrings -> WipSecurityClassification -> Domain.SecurityClassification
renderSecurityClassification strings (WipSecurityClassification field_name field_purpose field_securityLevel) =
  Domain.SecurityClassification (renderLabel strings field_name) (renderText strings field_purpose) (field_securityLevel)

type WipSecurityClassificationAssignment = Domain.SecurityClassificationAssignment
renderSecurityClassificationAssignment :: Span.RenderedStrings -> WipSecurityClassificationAssignment -> Domain.SecurityClassificationAssignment
renderSecurityClassificationAssignment _ value = value

data WipSecurityClassificationLevel
  = WipSecurityClassificationLevel
      { name :: !(WipLabel)
      }

renderSecurityClassificationLevel :: Span.RenderedStrings -> WipSecurityClassificationLevel -> Domain.SecurityClassificationLevel
renderSecurityClassificationLevel strings (WipSecurityClassificationLevel field_name) =
  Domain.SecurityClassificationLevel (renderLabel strings field_name)

data WipSerialNumberedEffectivity
  = WipSerialNumberedEffectivity
      { id :: !(WipIdentifier)
      , effectivityStartId :: !(WipIdentifier)
      , effectivityEndId :: !(P.Maybe (WipIdentifier))
      }

renderSerialNumberedEffectivity :: Span.RenderedStrings -> WipSerialNumberedEffectivity -> Domain.SerialNumberedEffectivity
renderSerialNumberedEffectivity strings (WipSerialNumberedEffectivity field_id field_effectivityStartId field_effectivityEndId) =
  Domain.SerialNumberedEffectivity (renderIdentifier strings field_id) (renderIdentifier strings field_effectivityStartId) (case field_effectivityEndId of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipShapeAspect
  = WipShapeAspect
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderShapeAspect :: Span.RenderedStrings -> WipShapeAspect -> Domain.ShapeAspect
renderShapeAspect strings (WipShapeAspect field_name field_description field_ofShape field_productDefinitional) =
  Domain.ShapeAspect (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipShapeAspectAssociativity
  = WipShapeAspectAssociativity
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderShapeAspectAssociativity :: Span.RenderedStrings -> WipShapeAspectAssociativity -> Domain.ShapeAspectAssociativity
renderShapeAspectAssociativity strings (WipShapeAspectAssociativity field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.ShapeAspectAssociativity (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipShapeAspectDerivingRelationship
  = WipShapeAspectDerivingRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderShapeAspectDerivingRelationship :: Span.RenderedStrings -> WipShapeAspectDerivingRelationship -> Domain.ShapeAspectDerivingRelationship
renderShapeAspectDerivingRelationship strings (WipShapeAspectDerivingRelationship field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.ShapeAspectDerivingRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipShapeAspectRelationship
  = WipShapeAspectRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderShapeAspectRelationship :: Span.RenderedStrings -> WipShapeAspectRelationship -> Domain.ShapeAspectRelationship
renderShapeAspectRelationship strings (WipShapeAspectRelationship field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.ShapeAspectRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipShapeAspectTransition
  = WipShapeAspectTransition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderShapeAspectTransition :: Span.RenderedStrings -> WipShapeAspectTransition -> Domain.ShapeAspectTransition
renderShapeAspectTransition strings (WipShapeAspectTransition field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.ShapeAspectTransition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

data WipShapeDefiningRelationship
  = WipShapeDefiningRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderShapeDefiningRelationship :: Span.RenderedStrings -> WipShapeDefiningRelationship -> Domain.ShapeDefiningRelationship
renderShapeDefiningRelationship strings (WipShapeDefiningRelationship field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Domain.ShapeDefiningRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

type WipShapeDefinitionRepresentation = Domain.ShapeDefinitionRepresentation
renderShapeDefinitionRepresentation :: Span.RenderedStrings -> WipShapeDefinitionRepresentation -> Domain.ShapeDefinitionRepresentation
renderShapeDefinitionRepresentation _ value = value

data WipShapeDimensionRepresentation
  = WipShapeDimensionRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderShapeDimensionRepresentation :: Span.RenderedStrings -> WipShapeDimensionRepresentation -> Domain.ShapeDimensionRepresentation
renderShapeDimensionRepresentation strings (WipShapeDimensionRepresentation field_name field_items field_contextOfItems) =
  Domain.ShapeDimensionRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipShapeRepresentation
  = WipShapeRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderShapeRepresentation :: Span.RenderedStrings -> WipShapeRepresentation -> Domain.ShapeRepresentation
renderShapeRepresentation strings (WipShapeRepresentation field_name field_items field_contextOfItems) =
  Domain.ShapeRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipShapeRepresentationRelationship
  = WipShapeRepresentationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(M.Ref (Domain.Representation))
      }

renderShapeRepresentationRelationship :: Span.RenderedStrings -> WipShapeRepresentationRelationship -> Domain.ShapeRepresentationRelationship
renderShapeRepresentationRelationship strings (WipShapeRepresentationRelationship field_name field_description field_rep1 field_rep2) =
  Domain.ShapeRepresentationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2)

data WipShapeRepresentationWithParameters
  = WipShapeRepresentationWithParameters
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderShapeRepresentationWithParameters :: Span.RenderedStrings -> WipShapeRepresentationWithParameters -> Domain.ShapeRepresentationWithParameters
renderShapeRepresentationWithParameters strings (WipShapeRepresentationWithParameters field_name field_items field_contextOfItems) =
  Domain.ShapeRepresentationWithParameters (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipShellBasedSurfaceModel
  = WipShellBasedSurfaceModel
      { name :: !(WipLabel)
      , sbsmBoundary :: !(S.SmallArray (Domain.Shell))
      }

renderShellBasedSurfaceModel :: Span.RenderedStrings -> WipShellBasedSurfaceModel -> Domain.ShellBasedSurfaceModel
renderShellBasedSurfaceModel strings (WipShellBasedSurfaceModel field_name field_sbsmBoundary) =
  Domain.ShellBasedSurfaceModel (renderLabel strings field_name) (field_sbsmBoundary)

type WipSiUnit = Domain.SiUnit
renderSiUnit :: Span.RenderedStrings -> WipSiUnit -> Domain.SiUnit
renderSiUnit _ value = value

type WipSimpleBooleanExpression = Domain.SimpleBooleanExpression
renderSimpleBooleanExpression :: Span.RenderedStrings -> WipSimpleBooleanExpression -> Domain.SimpleBooleanExpression
renderSimpleBooleanExpression _ value = value

type WipSimpleGenericExpression = Domain.SimpleGenericExpression
renderSimpleGenericExpression :: Span.RenderedStrings -> WipSimpleGenericExpression -> Domain.SimpleGenericExpression
renderSimpleGenericExpression _ value = value

type WipSimpleNumericExpression = Domain.SimpleNumericExpression
renderSimpleNumericExpression :: Span.RenderedStrings -> WipSimpleNumericExpression -> Domain.SimpleNumericExpression
renderSimpleNumericExpression _ value = value

type WipSimplePairRange = Domain.SimplePairRange
renderSimplePairRange :: Span.RenderedStrings -> WipSimplePairRange -> Domain.SimplePairRange
renderSimplePairRange _ value = value

type WipSimpleStringExpression = Domain.SimpleStringExpression
renderSimpleStringExpression :: Span.RenderedStrings -> WipSimpleStringExpression -> Domain.SimpleStringExpression
renderSimpleStringExpression _ value = value

type WipSinFunction = Domain.SinFunction
renderSinFunction :: Span.RenderedStrings -> WipSinFunction -> Domain.SinFunction
renderSinFunction _ value = value

type WipSlashExpression = Domain.SlashExpression
renderSlashExpression :: Span.RenderedStrings -> WipSlashExpression -> Domain.SlashExpression
renderSlashExpression _ value = value

data WipSlidingCurvePair
  = WipSlidingCurvePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , curve1 :: !(M.Ref (Domain.Curve))
      , curve2 :: !(M.Ref (Domain.Curve))
      , orientation :: !(P.Bool)
      }

renderSlidingCurvePair :: Span.RenderedStrings -> WipSlidingCurvePair -> Domain.SlidingCurvePair
renderSlidingCurvePair strings (WipSlidingCurvePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_curve1 field_curve2 field_orientation) =
  Domain.SlidingCurvePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_curve1) (field_curve2) (field_orientation)

type WipSlidingCurvePairValue = Domain.SlidingCurvePairValue
renderSlidingCurvePairValue :: Span.RenderedStrings -> WipSlidingCurvePairValue -> Domain.SlidingCurvePairValue
renderSlidingCurvePairValue _ value = value

data WipSlidingSurfacePair
  = WipSlidingSurfacePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , surface1 :: !(M.Ref (Domain.Surface))
      , surface2 :: !(M.Ref (Domain.Surface))
      , orientation :: !(P.Bool)
      }

renderSlidingSurfacePair :: Span.RenderedStrings -> WipSlidingSurfacePair -> Domain.SlidingSurfacePair
renderSlidingSurfacePair strings (WipSlidingSurfacePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_surface1 field_surface2 field_orientation) =
  Domain.SlidingSurfacePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_surface1) (field_surface2) (field_orientation)

type WipSlidingSurfacePairValue = Domain.SlidingSurfacePairValue
renderSlidingSurfacePairValue :: Span.RenderedStrings -> WipSlidingSurfacePairValue -> Domain.SlidingSurfacePairValue
renderSlidingSurfacePairValue _ value = value

data WipSlot
  = WipSlot
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderSlot :: Span.RenderedStrings -> WipSlot -> Domain.Slot
renderSlot strings (WipSlot field_name field_description) =
  Domain.Slot (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipSlotEnd
  = WipSlotEnd
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderSlotEnd :: Span.RenderedStrings -> WipSlotEnd -> Domain.SlotEnd
renderSlotEnd strings (WipSlotEnd field_name field_description field_ofShape field_productDefinitional) =
  Domain.SlotEnd (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipSolidAngleMeasureWithUnit
  = WipSolidAngleMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderSolidAngleMeasureWithUnit :: Span.RenderedStrings -> WipSolidAngleMeasureWithUnit -> Domain.SolidAngleMeasureWithUnit
renderSolidAngleMeasureWithUnit strings (WipSolidAngleMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.SolidAngleMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipSolidAngleUnit = Domain.SolidAngleUnit
renderSolidAngleUnit :: Span.RenderedStrings -> WipSolidAngleUnit -> Domain.SolidAngleUnit
renderSolidAngleUnit _ value = value

data WipSolidModel
  = WipSolidModel
      { name :: !(WipLabel)
      }

renderSolidModel :: Span.RenderedStrings -> WipSolidModel -> Domain.SolidModel
renderSolidModel strings (WipSolidModel field_name) =
  Domain.SolidModel (renderLabel strings field_name)

data WipSolidReplica
  = WipSolidReplica
      { name :: !(WipLabel)
      , parentSolid :: !(M.Ref (Domain.SolidModel))
      , transformation :: !(M.Ref (Domain.CartesianTransformationOperator3D))
      }

renderSolidReplica :: Span.RenderedStrings -> WipSolidReplica -> Domain.SolidReplica
renderSolidReplica strings (WipSolidReplica field_name field_parentSolid field_transformation) =
  Domain.SolidReplica (renderLabel strings field_name) (field_parentSolid) (field_transformation)

data WipSpecifiedHigherUsageOccurrence
  = WipSpecifiedHigherUsageOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , referenceDesignator :: !(P.Maybe (WipIdentifier))
      , upperUsage :: !(M.Ref (Domain.AssemblyComponentUsage))
      , nextUsage :: !(M.Ref (Domain.NextAssemblyUsageOccurrence))
      }

renderSpecifiedHigherUsageOccurrence :: Span.RenderedStrings -> WipSpecifiedHigherUsageOccurrence -> Domain.SpecifiedHigherUsageOccurrence
renderSpecifiedHigherUsageOccurrence strings (WipSpecifiedHigherUsageOccurrence field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition field_referenceDesignator field_upperUsage field_nextUsage) =
  Domain.SpecifiedHigherUsageOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition) (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) }) (field_upperUsage) (field_nextUsage)

data WipSphere
  = WipSphere
      { name :: !(WipLabel)
      , radius :: !(Domain.PositiveLengthMeasure)
      , centre :: !(M.Ref (Domain.Point))
      }

renderSphere :: Span.RenderedStrings -> WipSphere -> Domain.Sphere
renderSphere strings (WipSphere field_name field_radius field_centre) =
  Domain.Sphere (renderLabel strings field_name) (field_radius) (field_centre)

data WipSphericalPair
  = WipSphericalPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderSphericalPair :: Span.RenderedStrings -> WipSphericalPair -> Domain.SphericalPair
renderSphericalPair strings (WipSphericalPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.SphericalPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipSphericalPairRange = Domain.SphericalPairRange
renderSphericalPairRange :: Span.RenderedStrings -> WipSphericalPairRange -> Domain.SphericalPairRange
renderSphericalPairRange _ value = value

type WipSphericalPairValue = Domain.SphericalPairValue
renderSphericalPairValue :: Span.RenderedStrings -> WipSphericalPairValue -> Domain.SphericalPairValue
renderSphericalPairValue _ value = value

data WipSphericalSurface
  = WipSphericalSurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , radius :: !(Domain.PositiveLengthMeasure)
      }

renderSphericalSurface :: Span.RenderedStrings -> WipSphericalSurface -> Domain.SphericalSurface
renderSphericalSurface strings (WipSphericalSurface field_name field_position field_radius) =
  Domain.SphericalSurface (renderLabel strings field_name) (field_position) (field_radius)

type WipSqlMappableDefinedFunction = Domain.SqlMappableDefinedFunction
renderSqlMappableDefinedFunction :: Span.RenderedStrings -> WipSqlMappableDefinedFunction -> Domain.SqlMappableDefinedFunction
renderSqlMappableDefinedFunction _ value = value

type WipSquareRootFunction = Domain.SquareRootFunction
renderSquareRootFunction :: Span.RenderedStrings -> WipSquareRootFunction -> Domain.SquareRootFunction
renderSquareRootFunction _ value = value

data WipSquareUProfile
  = WipSquareUProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderSquareUProfile :: Span.RenderedStrings -> WipSquareUProfile -> Domain.SquareUProfile
renderSquareUProfile strings (WipSquareUProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.SquareUProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipStandardUncertainty
  = WipStandardUncertainty
      { measureName :: !(WipLabel)
      , description :: !(WipText)
      , uncertaintyValue :: !(P.Double)
      }

renderStandardUncertainty :: Span.RenderedStrings -> WipStandardUncertainty -> Domain.StandardUncertainty
renderStandardUncertainty strings (WipStandardUncertainty field_measureName field_description field_uncertaintyValue) =
  Domain.StandardUncertainty (renderLabel strings field_measureName) (renderText strings field_description) (field_uncertaintyValue)

data WipStraightnessTolerance
  = WipStraightnessTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderStraightnessTolerance :: Span.RenderedStrings -> WipStraightnessTolerance -> Domain.StraightnessTolerance
renderStraightnessTolerance strings (WipStraightnessTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.StraightnessTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

type WipStringDefinedFunction = Domain.StringDefinedFunction
renderStringDefinedFunction :: Span.RenderedStrings -> WipStringDefinedFunction -> Domain.StringDefinedFunction
renderStringDefinedFunction _ value = value

type WipStringExpression = Domain.StringExpression
renderStringExpression :: Span.RenderedStrings -> WipStringExpression -> Domain.StringExpression
renderStringExpression _ value = value

data WipStringLiteral
  = WipStringLiteral
      { theValue :: !(Span.TextValueSpan)
      }

renderStringLiteral :: Span.RenderedStrings -> WipStringLiteral -> Domain.StringLiteral
renderStringLiteral strings (WipStringLiteral field_theValue) =
  Domain.StringLiteral (Span.renderTextValue strings field_theValue)

type WipStringVariable = Domain.StringVariable
renderStringVariable :: Span.RenderedStrings -> WipStringVariable -> Domain.StringVariable
renderStringVariable _ value = value

data WipStructuredDimensionCallout
  = WipStructuredDimensionCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderStructuredDimensionCallout :: Span.RenderedStrings -> WipStructuredDimensionCallout -> Domain.StructuredDimensionCallout
renderStructuredDimensionCallout strings (WipStructuredDimensionCallout field_name field_contents) =
  Domain.StructuredDimensionCallout (renderLabel strings field_name) (field_contents)

data WipStyledItem
  = WipStyledItem
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(M.Ref (Domain.RepresentationItem))
      }

renderStyledItem :: Span.RenderedStrings -> WipStyledItem -> Domain.StyledItem
renderStyledItem strings (WipStyledItem field_name field_styles field_item) =
  Domain.StyledItem (renderLabel strings field_name) (field_styles) (field_item)

data WipSubedge
  = WipSubedge
      { name :: !(WipLabel)
      , edgeStart :: !(M.Ref (Domain.Vertex))
      , edgeEnd :: !(M.Ref (Domain.Vertex))
      , parentEdge :: !(M.Ref (Domain.Edge))
      }

renderSubedge :: Span.RenderedStrings -> WipSubedge -> Domain.Subedge
renderSubedge strings (WipSubedge field_name field_edgeStart field_edgeEnd field_parentEdge) =
  Domain.Subedge (renderLabel strings field_name) (field_edgeStart) (field_edgeEnd) (field_parentEdge)

data WipSubface
  = WipSubface
      { name :: !(WipLabel)
      , bounds :: !(A.PrimArray (M.Ref (Domain.FaceBound)))
      , parentFace :: !(M.Ref (Domain.Face))
      }

renderSubface :: Span.RenderedStrings -> WipSubface -> Domain.Subface
renderSubface strings (WipSubface field_name field_bounds field_parentFace) =
  Domain.Subface (renderLabel strings field_name) (field_bounds) (field_parentFace)

type WipSubstringExpression = Domain.SubstringExpression
renderSubstringExpression :: Span.RenderedStrings -> WipSubstringExpression -> Domain.SubstringExpression
renderSubstringExpression _ value = value

data WipSurface
  = WipSurface
      { name :: !(WipLabel)
      }

renderSurface :: Span.RenderedStrings -> WipSurface -> Domain.Surface
renderSurface strings (WipSurface field_name) =
  Domain.Surface (renderLabel strings field_name)

data WipSurfaceConditionCallout
  = WipSurfaceConditionCallout
      { name :: !(WipLabel)
      , contents :: !(S.SmallArray (Domain.DraughtingCalloutElement))
      }

renderSurfaceConditionCallout :: Span.RenderedStrings -> WipSurfaceConditionCallout -> Domain.SurfaceConditionCallout
renderSurfaceConditionCallout strings (WipSurfaceConditionCallout field_name field_contents) =
  Domain.SurfaceConditionCallout (renderLabel strings field_name) (field_contents)

data WipSurfaceCurve
  = WipSurfaceCurve
      { name :: !(WipLabel)
      , curve3D :: !(M.Ref (Domain.Curve))
      , associatedGeometry :: !(S.SmallArray (Domain.PcurveOrSurface))
      , masterRepresentation :: !(Domain.PreferredSurfaceCurveRepresentation)
      }

renderSurfaceCurve :: Span.RenderedStrings -> WipSurfaceCurve -> Domain.SurfaceCurve
renderSurfaceCurve strings (WipSurfaceCurve field_name field_curve3D field_associatedGeometry field_masterRepresentation) =
  Domain.SurfaceCurve (renderLabel strings field_name) (field_curve3D) (field_associatedGeometry) (field_masterRepresentation)

data WipSurfaceCurveSweptAreaSolid
  = WipSurfaceCurveSweptAreaSolid
      { name :: !(WipLabel)
      , sweptArea :: !(M.Ref (Domain.CurveBoundedSurface))
      , directrix :: !(M.Ref (Domain.Curve))
      , startParam :: !(P.Double)
      , endParam :: !(P.Double)
      , referenceSurface :: !(M.Ref (Domain.Surface))
      }

renderSurfaceCurveSweptAreaSolid :: Span.RenderedStrings -> WipSurfaceCurveSweptAreaSolid -> Domain.SurfaceCurveSweptAreaSolid
renderSurfaceCurveSweptAreaSolid strings (WipSurfaceCurveSweptAreaSolid field_name field_sweptArea field_directrix field_startParam field_endParam field_referenceSurface) =
  Domain.SurfaceCurveSweptAreaSolid (renderLabel strings field_name) (field_sweptArea) (field_directrix) (field_startParam) (field_endParam) (field_referenceSurface)

data WipSurfaceOfLinearExtrusion
  = WipSurfaceOfLinearExtrusion
      { name :: !(WipLabel)
      , sweptCurve :: !(M.Ref (Domain.Curve))
      , extrusionAxis :: !(M.Ref (Domain.Vector))
      }

renderSurfaceOfLinearExtrusion :: Span.RenderedStrings -> WipSurfaceOfLinearExtrusion -> Domain.SurfaceOfLinearExtrusion
renderSurfaceOfLinearExtrusion strings (WipSurfaceOfLinearExtrusion field_name field_sweptCurve field_extrusionAxis) =
  Domain.SurfaceOfLinearExtrusion (renderLabel strings field_name) (field_sweptCurve) (field_extrusionAxis)

data WipSurfaceOfRevolution
  = WipSurfaceOfRevolution
      { name :: !(WipLabel)
      , sweptCurve :: !(M.Ref (Domain.Curve))
      , axisPosition :: !(M.Ref (Domain.Axis1Placement))
      }

renderSurfaceOfRevolution :: Span.RenderedStrings -> WipSurfaceOfRevolution -> Domain.SurfaceOfRevolution
renderSurfaceOfRevolution strings (WipSurfaceOfRevolution field_name field_sweptCurve field_axisPosition) =
  Domain.SurfaceOfRevolution (renderLabel strings field_name) (field_sweptCurve) (field_axisPosition)

data WipSurfacePair
  = WipSurfacePair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , surface1 :: !(M.Ref (Domain.Surface))
      , surface2 :: !(M.Ref (Domain.Surface))
      , orientation :: !(P.Bool)
      }

renderSurfacePair :: Span.RenderedStrings -> WipSurfacePair -> Domain.SurfacePair
renderSurfacePair strings (WipSurfacePair field_name field_description field_transformItem1 field_transformItem2 field_joint field_surface1 field_surface2 field_orientation) =
  Domain.SurfacePair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_surface1) (field_surface2) (field_orientation)

type WipSurfacePairRange = Domain.SurfacePairRange
renderSurfacePairRange :: Span.RenderedStrings -> WipSurfacePairRange -> Domain.SurfacePairRange
renderSurfacePairRange _ value = value

type WipSurfacePatch = Domain.SurfacePatch
renderSurfacePatch :: Span.RenderedStrings -> WipSurfacePatch -> Domain.SurfacePatch
renderSurfacePatch _ value = value

data WipSurfaceProfileTolerance
  = WipSurfaceProfileTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderSurfaceProfileTolerance :: Span.RenderedStrings -> WipSurfaceProfileTolerance -> Domain.SurfaceProfileTolerance
renderSurfaceProfileTolerance strings (WipSurfaceProfileTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Domain.SurfaceProfileTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

type WipSurfaceRenderingProperties = Domain.SurfaceRenderingProperties
renderSurfaceRenderingProperties :: Span.RenderedStrings -> WipSurfaceRenderingProperties -> Domain.SurfaceRenderingProperties
renderSurfaceRenderingProperties _ value = value

data WipSurfaceReplica
  = WipSurfaceReplica
      { name :: !(WipLabel)
      , parentSurface :: !(M.Ref (Domain.Surface))
      , transformation :: !(M.Ref (Domain.CartesianTransformationOperator3D))
      }

renderSurfaceReplica :: Span.RenderedStrings -> WipSurfaceReplica -> Domain.SurfaceReplica
renderSurfaceReplica strings (WipSurfaceReplica field_name field_parentSurface field_transformation) =
  Domain.SurfaceReplica (renderLabel strings field_name) (field_parentSurface) (field_transformation)

data WipSurfaceSideStyle
  = WipSurfaceSideStyle
      { name :: !(WipLabel)
      , styles :: !(S.SmallArray (Domain.SurfaceStyleElementSelect))
      }

renderSurfaceSideStyle :: Span.RenderedStrings -> WipSurfaceSideStyle -> Domain.SurfaceSideStyle
renderSurfaceSideStyle strings (WipSurfaceSideStyle field_name field_styles) =
  Domain.SurfaceSideStyle (renderLabel strings field_name) (field_styles)

type WipSurfaceStyleBoundary = Domain.SurfaceStyleBoundary
renderSurfaceStyleBoundary :: Span.RenderedStrings -> WipSurfaceStyleBoundary -> Domain.SurfaceStyleBoundary
renderSurfaceStyleBoundary _ value = value

type WipSurfaceStyleControlGrid = Domain.SurfaceStyleControlGrid
renderSurfaceStyleControlGrid :: Span.RenderedStrings -> WipSurfaceStyleControlGrid -> Domain.SurfaceStyleControlGrid
renderSurfaceStyleControlGrid _ value = value

type WipSurfaceStyleFillArea = Domain.SurfaceStyleFillArea
renderSurfaceStyleFillArea :: Span.RenderedStrings -> WipSurfaceStyleFillArea -> Domain.SurfaceStyleFillArea
renderSurfaceStyleFillArea _ value = value

type WipSurfaceStyleParameterLine = Domain.SurfaceStyleParameterLine
renderSurfaceStyleParameterLine :: Span.RenderedStrings -> WipSurfaceStyleParameterLine -> Domain.SurfaceStyleParameterLine
renderSurfaceStyleParameterLine _ value = value

type WipSurfaceStyleReflectanceAmbient = Domain.SurfaceStyleReflectanceAmbient
renderSurfaceStyleReflectanceAmbient :: Span.RenderedStrings -> WipSurfaceStyleReflectanceAmbient -> Domain.SurfaceStyleReflectanceAmbient
renderSurfaceStyleReflectanceAmbient _ value = value

type WipSurfaceStyleReflectanceAmbientDiffuse = Domain.SurfaceStyleReflectanceAmbientDiffuse
renderSurfaceStyleReflectanceAmbientDiffuse :: Span.RenderedStrings -> WipSurfaceStyleReflectanceAmbientDiffuse -> Domain.SurfaceStyleReflectanceAmbientDiffuse
renderSurfaceStyleReflectanceAmbientDiffuse _ value = value

type WipSurfaceStyleReflectanceAmbientDiffuseSpecular = Domain.SurfaceStyleReflectanceAmbientDiffuseSpecular
renderSurfaceStyleReflectanceAmbientDiffuseSpecular :: Span.RenderedStrings -> WipSurfaceStyleReflectanceAmbientDiffuseSpecular -> Domain.SurfaceStyleReflectanceAmbientDiffuseSpecular
renderSurfaceStyleReflectanceAmbientDiffuseSpecular _ value = value

type WipSurfaceStyleRendering = Domain.SurfaceStyleRendering
renderSurfaceStyleRendering :: Span.RenderedStrings -> WipSurfaceStyleRendering -> Domain.SurfaceStyleRendering
renderSurfaceStyleRendering _ value = value

type WipSurfaceStyleRenderingWithProperties = Domain.SurfaceStyleRenderingWithProperties
renderSurfaceStyleRenderingWithProperties :: Span.RenderedStrings -> WipSurfaceStyleRenderingWithProperties -> Domain.SurfaceStyleRenderingWithProperties
renderSurfaceStyleRenderingWithProperties _ value = value

type WipSurfaceStyleSegmentationCurve = Domain.SurfaceStyleSegmentationCurve
renderSurfaceStyleSegmentationCurve :: Span.RenderedStrings -> WipSurfaceStyleSegmentationCurve -> Domain.SurfaceStyleSegmentationCurve
renderSurfaceStyleSegmentationCurve _ value = value

type WipSurfaceStyleSilhouette = Domain.SurfaceStyleSilhouette
renderSurfaceStyleSilhouette :: Span.RenderedStrings -> WipSurfaceStyleSilhouette -> Domain.SurfaceStyleSilhouette
renderSurfaceStyleSilhouette _ value = value

type WipSurfaceStyleTransparent = Domain.SurfaceStyleTransparent
renderSurfaceStyleTransparent :: Span.RenderedStrings -> WipSurfaceStyleTransparent -> Domain.SurfaceStyleTransparent
renderSurfaceStyleTransparent _ value = value

type WipSurfaceStyleUsage = Domain.SurfaceStyleUsage
renderSurfaceStyleUsage :: Span.RenderedStrings -> WipSurfaceStyleUsage -> Domain.SurfaceStyleUsage
renderSurfaceStyleUsage _ value = value

data WipSurfaceTextureRepresentation
  = WipSurfaceTextureRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderSurfaceTextureRepresentation :: Span.RenderedStrings -> WipSurfaceTextureRepresentation -> Domain.SurfaceTextureRepresentation
renderSurfaceTextureRepresentation strings (WipSurfaceTextureRepresentation field_name field_items field_contextOfItems) =
  Domain.SurfaceTextureRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipSweptAreaSolid
  = WipSweptAreaSolid
      { name :: !(WipLabel)
      , sweptArea :: !(M.Ref (Domain.CurveBoundedSurface))
      }

renderSweptAreaSolid :: Span.RenderedStrings -> WipSweptAreaSolid -> Domain.SweptAreaSolid
renderSweptAreaSolid strings (WipSweptAreaSolid field_name field_sweptArea) =
  Domain.SweptAreaSolid (renderLabel strings field_name) (field_sweptArea)

data WipSweptDiskSolid
  = WipSweptDiskSolid
      { name :: !(WipLabel)
      , directrix :: !(M.Ref (Domain.Curve))
      , radius :: !(Domain.PositiveLengthMeasure)
      , innerRadius :: !(P.Maybe (Domain.PositiveLengthMeasure))
      , startParam :: !(P.Double)
      , endParam :: !(P.Double)
      }

renderSweptDiskSolid :: Span.RenderedStrings -> WipSweptDiskSolid -> Domain.SweptDiskSolid
renderSweptDiskSolid strings (WipSweptDiskSolid field_name field_directrix field_radius field_innerRadius field_startParam field_endParam) =
  Domain.SweptDiskSolid (renderLabel strings field_name) (field_directrix) (field_radius) (field_innerRadius) (field_startParam) (field_endParam)

data WipSweptFaceSolid
  = WipSweptFaceSolid
      { name :: !(WipLabel)
      , sweptFace :: !(M.Ref (Domain.FaceSurface))
      }

renderSweptFaceSolid :: Span.RenderedStrings -> WipSweptFaceSolid -> Domain.SweptFaceSolid
renderSweptFaceSolid strings (WipSweptFaceSolid field_name field_sweptFace) =
  Domain.SweptFaceSolid (renderLabel strings field_name) (field_sweptFace)

data WipSweptSurface
  = WipSweptSurface
      { name :: !(WipLabel)
      , sweptCurve :: !(M.Ref (Domain.Curve))
      }

renderSweptSurface :: Span.RenderedStrings -> WipSweptSurface -> Domain.SweptSurface
renderSweptSurface strings (WipSweptSurface field_name field_sweptCurve) =
  Domain.SweptSurface (renderLabel strings field_name) (field_sweptCurve)

type WipSymbolColour = Domain.SymbolColour
renderSymbolColour :: Span.RenderedStrings -> WipSymbolColour -> Domain.SymbolColour
renderSymbolColour _ value = value

data WipSymbolRepresentation
  = WipSymbolRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderSymbolRepresentation :: Span.RenderedStrings -> WipSymbolRepresentation -> Domain.SymbolRepresentation
renderSymbolRepresentation strings (WipSymbolRepresentation field_name field_items field_contextOfItems) =
  Domain.SymbolRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipSymbolRepresentationMap = Domain.SymbolRepresentationMap
renderSymbolRepresentationMap :: Span.RenderedStrings -> WipSymbolRepresentationMap -> Domain.SymbolRepresentationMap
renderSymbolRepresentationMap _ value = value

data WipSymbolStyle
  = WipSymbolStyle
      { name :: !(WipLabel)
      , styleOfSymbol :: !(Domain.SymbolStyleSelect)
      }

renderSymbolStyle :: Span.RenderedStrings -> WipSymbolStyle -> Domain.SymbolStyle
renderSymbolStyle strings (WipSymbolStyle field_name field_styleOfSymbol) =
  Domain.SymbolStyle (renderLabel strings field_name) (field_styleOfSymbol)

data WipSymbolTarget
  = WipSymbolTarget
      { name :: !(WipLabel)
      , placement :: !(Domain.Axis2Placement)
      , xScale :: !(Domain.PositiveRatioMeasure)
      , yScale :: !(Domain.PositiveRatioMeasure)
      }

renderSymbolTarget :: Span.RenderedStrings -> WipSymbolTarget -> Domain.SymbolTarget
renderSymbolTarget strings (WipSymbolTarget field_name field_placement field_xScale field_yScale) =
  Domain.SymbolTarget (renderLabel strings field_name) (field_placement) (field_xScale) (field_yScale)

data WipSymmetricShapeAspect
  = WipSymmetricShapeAspect
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderSymmetricShapeAspect :: Span.RenderedStrings -> WipSymmetricShapeAspect -> Domain.SymmetricShapeAspect
renderSymmetricShapeAspect strings (WipSymmetricShapeAspect field_name field_description field_ofShape field_productDefinitional) =
  Domain.SymmetricShapeAspect (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipSymmetryTolerance
  = WipSymmetryTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderSymmetryTolerance :: Span.RenderedStrings -> WipSymmetryTolerance -> Domain.SymmetryTolerance
renderSymmetryTolerance strings (WipSymmetryTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.SymmetryTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipTactileAppearanceRepresentation
  = WipTactileAppearanceRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderTactileAppearanceRepresentation :: Span.RenderedStrings -> WipTactileAppearanceRepresentation -> Domain.TactileAppearanceRepresentation
renderTactileAppearanceRepresentation strings (WipTactileAppearanceRepresentation field_name field_items field_contextOfItems) =
  Domain.TactileAppearanceRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

type WipTanFunction = Domain.TanFunction
renderTanFunction :: Span.RenderedStrings -> WipTanFunction -> Domain.TanFunction
renderTanFunction _ value = value

data WipTangent
  = WipTangent
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderTangent :: Span.RenderedStrings -> WipTangent -> Domain.Tangent
renderTangent strings (WipTangent field_name field_description field_ofShape field_productDefinitional) =
  Domain.Tangent (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipTaper
  = WipTaper
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderTaper :: Span.RenderedStrings -> WipTaper -> Domain.Taper
renderTaper strings (WipTaper field_name field_description field_ofShape field_productDefinitional) =
  Domain.Taper (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipTeeProfile
  = WipTeeProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderTeeProfile :: Span.RenderedStrings -> WipTeeProfile -> Domain.TeeProfile
renderTeeProfile strings (WipTeeProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.TeeProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipTerminatorSymbol
  = WipTerminatorSymbol
      { name :: !(WipLabel)
      , styles :: !(A.PrimArray (M.Ref (Domain.PresentationStyleAssignment)))
      , item :: !(Domain.AnnotationSymbolOccurrenceItem)
      , annotatedCurve :: !(M.Ref (Domain.AnnotationCurveOccurrence))
      }

renderTerminatorSymbol :: Span.RenderedStrings -> WipTerminatorSymbol -> Domain.TerminatorSymbol
renderTerminatorSymbol strings (WipTerminatorSymbol field_name field_styles field_item field_annotatedCurve) =
  Domain.TerminatorSymbol (renderLabel strings field_name) (field_styles) (field_item) (field_annotatedCurve)

data WipTextLiteral
  = WipTextLiteral
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      }

renderTextLiteral :: Span.RenderedStrings -> WipTextLiteral -> Domain.TextLiteral
renderTextLiteral strings (WipTextLiteral field_name field_literal field_placement field_alignment field_path field_font) =
  Domain.TextLiteral (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font)

data WipTextLiteralWithAssociatedCurves
  = WipTextLiteralWithAssociatedCurves
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , associatedCurves :: !(A.PrimArray (M.Ref (Domain.Curve)))
      }

renderTextLiteralWithAssociatedCurves :: Span.RenderedStrings -> WipTextLiteralWithAssociatedCurves -> Domain.TextLiteralWithAssociatedCurves
renderTextLiteralWithAssociatedCurves strings (WipTextLiteralWithAssociatedCurves field_name field_literal field_placement field_alignment field_path field_font field_associatedCurves) =
  Domain.TextLiteralWithAssociatedCurves (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (field_associatedCurves)

data WipTextLiteralWithBlankingBox
  = WipTextLiteralWithBlankingBox
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , blanking :: !(M.Ref (Domain.PlanarBox))
      }

renderTextLiteralWithBlankingBox :: Span.RenderedStrings -> WipTextLiteralWithBlankingBox -> Domain.TextLiteralWithBlankingBox
renderTextLiteralWithBlankingBox strings (WipTextLiteralWithBlankingBox field_name field_literal field_placement field_alignment field_path field_font field_blanking) =
  Domain.TextLiteralWithBlankingBox (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (field_blanking)

data WipTextLiteralWithDelineation
  = WipTextLiteralWithDelineation
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , delineation :: !(WipTextDelineation)
      }

renderTextLiteralWithDelineation :: Span.RenderedStrings -> WipTextLiteralWithDelineation -> Domain.TextLiteralWithDelineation
renderTextLiteralWithDelineation strings (WipTextLiteralWithDelineation field_name field_literal field_placement field_alignment field_path field_font field_delineation) =
  Domain.TextLiteralWithDelineation (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (renderTextDelineation strings field_delineation)

data WipTextLiteralWithExtent
  = WipTextLiteralWithExtent
      { name :: !(WipLabel)
      , literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      , extent :: !(M.Ref (Domain.PlanarExtent))
      }

renderTextLiteralWithExtent :: Span.RenderedStrings -> WipTextLiteralWithExtent -> Domain.TextLiteralWithExtent
renderTextLiteralWithExtent strings (WipTextLiteralWithExtent field_name field_literal field_placement field_alignment field_path field_font field_extent) =
  Domain.TextLiteralWithExtent (renderLabel strings field_name) (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font) (field_extent)

data WipTextStringRepresentation
  = WipTextStringRepresentation
      { name :: !(WipLabel)
      , items :: !(S.SmallArray (Domain.TextStringRepresentationItem))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderTextStringRepresentation :: Span.RenderedStrings -> WipTextStringRepresentation -> Domain.TextStringRepresentation
renderTextStringRepresentation strings (WipTextStringRepresentation field_name field_items field_contextOfItems) =
  Domain.TextStringRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipTextStyle
  = WipTextStyle
      { name :: !(WipLabel)
      , characterAppearance :: !(Domain.CharacterStyleSelect)
      }

renderTextStyle :: Span.RenderedStrings -> WipTextStyle -> Domain.TextStyle
renderTextStyle strings (WipTextStyle field_name field_characterAppearance) =
  Domain.TextStyle (renderLabel strings field_name) (field_characterAppearance)

type WipTextStyleForDefinedFont = Domain.TextStyleForDefinedFont
renderTextStyleForDefinedFont :: Span.RenderedStrings -> WipTextStyleForDefinedFont -> Domain.TextStyleForDefinedFont
renderTextStyleForDefinedFont _ value = value

data WipTextStyleWithBoxCharacteristics
  = WipTextStyleWithBoxCharacteristics
      { name :: !(WipLabel)
      , characterAppearance :: !(Domain.CharacterStyleSelect)
      , characteristics :: !(S.SmallArray (Domain.BoxCharacteristicSelect))
      }

renderTextStyleWithBoxCharacteristics :: Span.RenderedStrings -> WipTextStyleWithBoxCharacteristics -> Domain.TextStyleWithBoxCharacteristics
renderTextStyleWithBoxCharacteristics strings (WipTextStyleWithBoxCharacteristics field_name field_characterAppearance field_characteristics) =
  Domain.TextStyleWithBoxCharacteristics (renderLabel strings field_name) (field_characterAppearance) (field_characteristics)

data WipTextStyleWithMirror
  = WipTextStyleWithMirror
      { name :: !(WipLabel)
      , characterAppearance :: !(Domain.CharacterStyleSelect)
      , mirrorPlacement :: !(Domain.Axis2Placement)
      }

renderTextStyleWithMirror :: Span.RenderedStrings -> WipTextStyleWithMirror -> Domain.TextStyleWithMirror
renderTextStyleWithMirror strings (WipTextStyleWithMirror field_name field_characterAppearance field_mirrorPlacement) =
  Domain.TextStyleWithMirror (renderLabel strings field_name) (field_characterAppearance) (field_mirrorPlacement)

data WipTextStyleWithSpacing
  = WipTextStyleWithSpacing
      { name :: !(WipLabel)
      , characterAppearance :: !(Domain.CharacterStyleSelect)
      , characterSpacing :: !(WipCharacterSpacingSelect)
      }

renderTextStyleWithSpacing :: Span.RenderedStrings -> WipTextStyleWithSpacing -> Domain.TextStyleWithSpacing
renderTextStyleWithSpacing strings (WipTextStyleWithSpacing field_name field_characterAppearance field_characterSpacing) =
  Domain.TextStyleWithSpacing (renderLabel strings field_name) (field_characterAppearance) (renderCharacterSpacingSelect strings field_characterSpacing)

data WipThermodynamicTemperatureMeasureWithUnit
  = WipThermodynamicTemperatureMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderThermodynamicTemperatureMeasureWithUnit :: Span.RenderedStrings -> WipThermodynamicTemperatureMeasureWithUnit -> Domain.ThermodynamicTemperatureMeasureWithUnit
renderThermodynamicTemperatureMeasureWithUnit strings (WipThermodynamicTemperatureMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.ThermodynamicTemperatureMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipThermodynamicTemperatureUnit = Domain.ThermodynamicTemperatureUnit
renderThermodynamicTemperatureUnit :: Span.RenderedStrings -> WipThermodynamicTemperatureUnit -> Domain.ThermodynamicTemperatureUnit
renderThermodynamicTemperatureUnit _ value = value

data WipThread
  = WipThread
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderThread :: Span.RenderedStrings -> WipThread -> Domain.Thread
renderThread strings (WipThread field_name field_description) =
  Domain.Thread (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipTimeInterval
  = WipTimeInterval
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderTimeInterval :: Span.RenderedStrings -> WipTimeInterval -> Domain.TimeInterval
renderTimeInterval strings (WipTimeInterval field_id field_name field_description) =
  Domain.TimeInterval (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipTimeIntervalAssignment = Domain.TimeIntervalAssignment
renderTimeIntervalAssignment :: Span.RenderedStrings -> WipTimeIntervalAssignment -> Domain.TimeIntervalAssignment
renderTimeIntervalAssignment _ value = value

data WipTimeIntervalBasedEffectivity
  = WipTimeIntervalBasedEffectivity
      { id :: !(WipIdentifier)
      , effectivityPeriod :: !(M.Ref (Domain.TimeInterval))
      }

renderTimeIntervalBasedEffectivity :: Span.RenderedStrings -> WipTimeIntervalBasedEffectivity -> Domain.TimeIntervalBasedEffectivity
renderTimeIntervalBasedEffectivity strings (WipTimeIntervalBasedEffectivity field_id field_effectivityPeriod) =
  Domain.TimeIntervalBasedEffectivity (renderIdentifier strings field_id) (field_effectivityPeriod)

data WipTimeIntervalRole
  = WipTimeIntervalRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderTimeIntervalRole :: Span.RenderedStrings -> WipTimeIntervalRole -> Domain.TimeIntervalRole
renderTimeIntervalRole strings (WipTimeIntervalRole field_name field_description) =
  Domain.TimeIntervalRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipTimeIntervalWithBounds
  = WipTimeIntervalWithBounds
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , primaryBound :: !(P.Maybe (Domain.DateTimeOrEventOccurrence))
      , secondaryBound :: !(P.Maybe (Domain.DateTimeOrEventOccurrence))
      , duration :: !(P.Maybe (M.Ref (Domain.TimeMeasureWithUnit)))
      }

renderTimeIntervalWithBounds :: Span.RenderedStrings -> WipTimeIntervalWithBounds -> Domain.TimeIntervalWithBounds
renderTimeIntervalWithBounds strings (WipTimeIntervalWithBounds field_id field_name field_description field_primaryBound field_secondaryBound field_duration) =
  Domain.TimeIntervalWithBounds (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_primaryBound) (field_secondaryBound) (field_duration)

data WipTimeMeasureWithUnit
  = WipTimeMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderTimeMeasureWithUnit :: Span.RenderedStrings -> WipTimeMeasureWithUnit -> Domain.TimeMeasureWithUnit
renderTimeMeasureWithUnit strings (WipTimeMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.TimeMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipTimeUnit = Domain.TimeUnit
renderTimeUnit :: Span.RenderedStrings -> WipTimeUnit -> Domain.TimeUnit
renderTimeUnit _ value = value

type WipToleranceValue = Domain.ToleranceValue
renderToleranceValue :: Span.RenderedStrings -> WipToleranceValue -> Domain.ToleranceValue
renderToleranceValue _ value = value

data WipToleranceZone
  = WipToleranceZone
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      , definingTolerance :: !(A.PrimArray (M.Ref (Domain.GeometricTolerance)))
      , form :: !(M.Ref (Domain.ToleranceZoneForm))
      }

renderToleranceZone :: Span.RenderedStrings -> WipToleranceZone -> Domain.ToleranceZone
renderToleranceZone strings (WipToleranceZone field_name field_description field_ofShape field_productDefinitional field_definingTolerance field_form) =
  Domain.ToleranceZone (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional) (field_definingTolerance) (field_form)

type WipToleranceZoneDefinition = Domain.ToleranceZoneDefinition
renderToleranceZoneDefinition :: Span.RenderedStrings -> WipToleranceZoneDefinition -> Domain.ToleranceZoneDefinition
renderToleranceZoneDefinition _ value = value

data WipToleranceZoneForm
  = WipToleranceZoneForm
      { name :: !(WipLabel)
      }

renderToleranceZoneForm :: Span.RenderedStrings -> WipToleranceZoneForm -> Domain.ToleranceZoneForm
renderToleranceZoneForm strings (WipToleranceZoneForm field_name) =
  Domain.ToleranceZoneForm (renderLabel strings field_name)

data WipTopologicalRepresentationItem
  = WipTopologicalRepresentationItem
      { name :: !(WipLabel)
      }

renderTopologicalRepresentationItem :: Span.RenderedStrings -> WipTopologicalRepresentationItem -> Domain.TopologicalRepresentationItem
renderTopologicalRepresentationItem strings (WipTopologicalRepresentationItem field_name) =
  Domain.TopologicalRepresentationItem (renderLabel strings field_name)

data WipToroidalSurface
  = WipToroidalSurface
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis2Placement3D))
      , majorRadius :: !(Domain.PositiveLengthMeasure)
      , minorRadius :: !(Domain.PositiveLengthMeasure)
      }

renderToroidalSurface :: Span.RenderedStrings -> WipToroidalSurface -> Domain.ToroidalSurface
renderToroidalSurface strings (WipToroidalSurface field_name field_position field_majorRadius field_minorRadius) =
  Domain.ToroidalSurface (renderLabel strings field_name) (field_position) (field_majorRadius) (field_minorRadius)

data WipTorus
  = WipTorus
      { name :: !(WipLabel)
      , position :: !(M.Ref (Domain.Axis1Placement))
      , majorRadius :: !(Domain.PositiveLengthMeasure)
      , minorRadius :: !(Domain.PositiveLengthMeasure)
      }

renderTorus :: Span.RenderedStrings -> WipTorus -> Domain.Torus
renderTorus strings (WipTorus field_name field_position field_majorRadius field_minorRadius) =
  Domain.Torus (renderLabel strings field_name) (field_position) (field_majorRadius) (field_minorRadius)

data WipTotalRunoutTolerance
  = WipTotalRunoutTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , datumSystem :: !(A.PrimArray (M.Ref (Domain.DatumReference)))
      }

renderTotalRunoutTolerance :: Span.RenderedStrings -> WipTotalRunoutTolerance -> Domain.TotalRunoutTolerance
renderTotalRunoutTolerance strings (WipTotalRunoutTolerance field_name field_description field_magnitude field_tolerancedShapeAspect field_datumSystem) =
  Domain.TotalRunoutTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect) (field_datumSystem)

data WipTransitionFeature
  = WipTransitionFeature
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderTransitionFeature :: Span.RenderedStrings -> WipTransitionFeature -> Domain.TransitionFeature
renderTransitionFeature strings (WipTransitionFeature field_name field_description field_ofShape field_productDefinitional) =
  Domain.TransitionFeature (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipTrimmedCurve
  = WipTrimmedCurve
      { name :: !(WipLabel)
      , basisCurve :: !(M.Ref (Domain.Curve))
      , trim1 :: !(S.SmallArray (Domain.TrimmingSelect))
      , trim2 :: !(S.SmallArray (Domain.TrimmingSelect))
      , senseAgreement :: !(P.Bool)
      , masterRepresentation :: !(Domain.TrimmingPreference)
      }

renderTrimmedCurve :: Span.RenderedStrings -> WipTrimmedCurve -> Domain.TrimmedCurve
renderTrimmedCurve strings (WipTrimmedCurve field_name field_basisCurve field_trim1 field_trim2 field_senseAgreement field_masterRepresentation) =
  Domain.TrimmedCurve (renderLabel strings field_name) (field_basisCurve) (field_trim1) (field_trim2) (field_senseAgreement) (field_masterRepresentation)

data WipTwoDirectionRepeatFactor
  = WipTwoDirectionRepeatFactor
      { name :: !(WipLabel)
      , repeatFactor :: !(M.Ref (Domain.Vector))
      , secondRepeatFactor :: !(M.Ref (Domain.Vector))
      }

renderTwoDirectionRepeatFactor :: Span.RenderedStrings -> WipTwoDirectionRepeatFactor -> Domain.TwoDirectionRepeatFactor
renderTwoDirectionRepeatFactor strings (WipTwoDirectionRepeatFactor field_name field_repeatFactor field_secondRepeatFactor) =
  Domain.TwoDirectionRepeatFactor (renderLabel strings field_name) (field_repeatFactor) (field_secondRepeatFactor)

data WipTypeQualifier
  = WipTypeQualifier
      { name :: !(WipLabel)
      }

renderTypeQualifier :: Span.RenderedStrings -> WipTypeQualifier -> Domain.TypeQualifier
renderTypeQualifier strings (WipTypeQualifier field_name) =
  Domain.TypeQualifier (renderLabel strings field_name)

type WipUnaryBooleanExpression = Domain.UnaryBooleanExpression
renderUnaryBooleanExpression :: Span.RenderedStrings -> WipUnaryBooleanExpression -> Domain.UnaryBooleanExpression
renderUnaryBooleanExpression _ value = value

type WipUnaryFunctionCall = Domain.UnaryFunctionCall
renderUnaryFunctionCall :: Span.RenderedStrings -> WipUnaryFunctionCall -> Domain.UnaryFunctionCall
renderUnaryFunctionCall _ value = value

type WipUnaryGenericExpression = Domain.UnaryGenericExpression
renderUnaryGenericExpression :: Span.RenderedStrings -> WipUnaryGenericExpression -> Domain.UnaryGenericExpression
renderUnaryGenericExpression _ value = value

type WipUnaryNumericExpression = Domain.UnaryNumericExpression
renderUnaryNumericExpression :: Span.RenderedStrings -> WipUnaryNumericExpression -> Domain.UnaryNumericExpression
renderUnaryNumericExpression _ value = value

data WipUncertaintyAssignedRepresentation
  = WipUncertaintyAssignedRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      , uncertainty :: !(A.PrimArray (M.Ref (Domain.UncertaintyMeasureWithUnit)))
      }

renderUncertaintyAssignedRepresentation :: Span.RenderedStrings -> WipUncertaintyAssignedRepresentation -> Domain.UncertaintyAssignedRepresentation
renderUncertaintyAssignedRepresentation strings (WipUncertaintyAssignedRepresentation field_name field_items field_contextOfItems field_uncertainty) =
  Domain.UncertaintyAssignedRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems) (field_uncertainty)

data WipUncertaintyMeasureWithUnit
  = WipUncertaintyMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderUncertaintyMeasureWithUnit :: Span.RenderedStrings -> WipUncertaintyMeasureWithUnit -> Domain.UncertaintyMeasureWithUnit
renderUncertaintyMeasureWithUnit strings (WipUncertaintyMeasureWithUnit field_valueComponent field_unitComponent field_name field_description) =
  Domain.UncertaintyMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipUncertaintyQualifier
  = WipUncertaintyQualifier
      { measureName :: !(WipLabel)
      , description :: !(WipText)
      }

renderUncertaintyQualifier :: Span.RenderedStrings -> WipUncertaintyQualifier -> Domain.UncertaintyQualifier
renderUncertaintyQualifier strings (WipUncertaintyQualifier field_measureName field_description) =
  Domain.UncertaintyQualifier (renderLabel strings field_measureName) (renderText strings field_description)

data WipUnconstrainedPair
  = WipUnconstrainedPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      }

renderUnconstrainedPair :: Span.RenderedStrings -> WipUnconstrainedPair -> Domain.UnconstrainedPair
renderUnconstrainedPair strings (WipUnconstrainedPair field_name field_description field_transformItem1 field_transformItem2 field_joint) =
  Domain.UnconstrainedPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint)

type WipUnconstrainedPairValue = Domain.UnconstrainedPairValue
renderUnconstrainedPairValue :: Span.RenderedStrings -> WipUnconstrainedPairValue -> Domain.UnconstrainedPairValue
renderUnconstrainedPairValue _ value = value

data WipUniformCurve
  = WipUniformCurve
      { name :: !(WipLabel)
      , degree :: !(I.Int64)
      , controlPointsList :: !(A.PrimArray (M.Ref (Domain.CartesianPoint)))
      , curveForm :: !(Domain.BSplineCurveForm)
      , closedCurve :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderUniformCurve :: Span.RenderedStrings -> WipUniformCurve -> Domain.UniformCurve
renderUniformCurve strings (WipUniformCurve field_name field_degree field_controlPointsList field_curveForm field_closedCurve field_selfIntersect) =
  Domain.UniformCurve (renderLabel strings field_name) (field_degree) (field_controlPointsList) (field_curveForm) (field_closedCurve) (field_selfIntersect)

data WipUniformSurface
  = WipUniformSurface
      { name :: !(WipLabel)
      , uDegree :: !(I.Int64)
      , vDegree :: !(I.Int64)
      , controlPointsList :: !(S.SmallArray (A.PrimArray (M.Ref (Domain.CartesianPoint))))
      , surfaceForm :: !(Domain.BSplineSurfaceForm)
      , uClosed :: !(M.Logical)
      , vClosed :: !(M.Logical)
      , selfIntersect :: !(M.Logical)
      }

renderUniformSurface :: Span.RenderedStrings -> WipUniformSurface -> Domain.UniformSurface
renderUniformSurface strings (WipUniformSurface field_name field_uDegree field_vDegree field_controlPointsList field_surfaceForm field_uClosed field_vClosed field_selfIntersect) =
  Domain.UniformSurface (renderLabel strings field_name) (field_uDegree) (field_vDegree) (field_controlPointsList) (field_surfaceForm) (field_uClosed) (field_vClosed) (field_selfIntersect)

data WipUniversalPair
  = WipUniversalPair
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      , joint :: !(M.Ref (Domain.KinematicJoint))
      , inputSkewAngle :: !(P.Maybe (Domain.PlaneAngleMeasure))
      }

renderUniversalPair :: Span.RenderedStrings -> WipUniversalPair -> Domain.UniversalPair
renderUniversalPair strings (WipUniversalPair field_name field_description field_transformItem1 field_transformItem2 field_joint field_inputSkewAngle) =
  Domain.UniversalPair (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2) (field_joint) (field_inputSkewAngle)

type WipUniversalPairRange = Domain.UniversalPairRange
renderUniversalPairRange :: Span.RenderedStrings -> WipUniversalPairRange -> Domain.UniversalPairRange
renderUniversalPairRange _ value = value

type WipUniversalPairValue = Domain.UniversalPairValue
renderUniversalPairValue :: Span.RenderedStrings -> WipUniversalPairValue -> Domain.UniversalPairValue
renderUniversalPairValue _ value = value

type WipValueFunction = Domain.ValueFunction
renderValueFunction :: Span.RenderedStrings -> WipValueFunction -> Domain.ValueFunction
renderValueFunction _ value = value

data WipValueRange
  = WipValueRange
      { name :: !(WipLabel)
      , itemElement :: !(Domain.CompoundItemDefinition)
      }

renderValueRange :: Span.RenderedStrings -> WipValueRange -> Domain.ValueRange
renderValueRange strings (WipValueRange field_name field_itemElement) =
  Domain.ValueRange (renderLabel strings field_name) (field_itemElement)

data WipValueRepresentationItem
  = WipValueRepresentationItem
      { name :: !(WipLabel)
      , valueComponent :: !(WipMeasureValue)
      }

renderValueRepresentationItem :: Span.RenderedStrings -> WipValueRepresentationItem -> Domain.ValueRepresentationItem
renderValueRepresentationItem strings (WipValueRepresentationItem field_name field_valueComponent) =
  Domain.ValueRepresentationItem (renderLabel strings field_name) (renderMeasureValue strings field_valueComponent)

type WipVariable = Domain.Variable
renderVariable :: Span.RenderedStrings -> WipVariable -> Domain.Variable
renderVariable _ value = value

type WipVariableSemantics = Domain.VariableSemantics
renderVariableSemantics :: Span.RenderedStrings -> WipVariableSemantics -> Domain.VariableSemantics
renderVariableSemantics _ value = value

data WipVector
  = WipVector
      { name :: !(WipLabel)
      , orientation :: !(M.Ref (Domain.Direction))
      , magnitude :: !(Domain.LengthMeasure)
      }

renderVector :: Span.RenderedStrings -> WipVector -> Domain.Vector
renderVector strings (WipVector field_name field_orientation field_magnitude) =
  Domain.Vector (renderLabel strings field_name) (field_orientation) (field_magnitude)

data WipVectorStyle
  = WipVectorStyle
      { preDefinedItemName :: !(WipLabel)
      , curveStyleName :: !(WipLabel)
      , curveFont :: !(Domain.CurveFontOrScaledCurveFontSelect)
      , curveWidth :: !(WipSizeSelect)
      , curveColour :: !(M.Ref (Domain.Colour))
      }

renderVectorStyle :: Span.RenderedStrings -> WipVectorStyle -> Domain.VectorStyle
renderVectorStyle strings (WipVectorStyle field_preDefinedItemName field_curveStyleName field_curveFont field_curveWidth field_curveColour) =
  Domain.VectorStyle (renderLabel strings field_preDefinedItemName) (renderLabel strings field_curveStyleName) (field_curveFont) (renderSizeSelect strings field_curveWidth) (field_curveColour)

data WipVeeProfile
  = WipVeeProfile
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderVeeProfile :: Span.RenderedStrings -> WipVeeProfile -> Domain.VeeProfile
renderVeeProfile strings (WipVeeProfile field_name field_description field_ofShape field_productDefinitional) =
  Domain.VeeProfile (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

data WipVersionedActionRequest
  = WipVersionedActionRequest
      { id :: !(WipIdentifier)
      , version :: !(WipLabel)
      , purpose :: !(WipText)
      , description :: !(P.Maybe (WipText))
      }

renderVersionedActionRequest :: Span.RenderedStrings -> WipVersionedActionRequest -> Domain.VersionedActionRequest
renderVersionedActionRequest strings (WipVersionedActionRequest field_id field_version field_purpose field_description) =
  Domain.VersionedActionRequest (renderIdentifier strings field_id) (renderLabel strings field_version) (renderText strings field_purpose) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipVersionedActionRequestRelationship
  = WipVersionedActionRequestRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingVersionedActionRequest :: !(M.Ref (Domain.VersionedActionRequest))
      , relatedVersionedActionRequest :: !(M.Ref (Domain.VersionedActionRequest))
      }

renderVersionedActionRequestRelationship :: Span.RenderedStrings -> WipVersionedActionRequestRelationship -> Domain.VersionedActionRequestRelationship
renderVersionedActionRequestRelationship strings (WipVersionedActionRequestRelationship field_id field_name field_description field_relatingVersionedActionRequest field_relatedVersionedActionRequest) =
  Domain.VersionedActionRequestRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingVersionedActionRequest) (field_relatedVersionedActionRequest)

data WipVertex
  = WipVertex
      { name :: !(WipLabel)
      }

renderVertex :: Span.RenderedStrings -> WipVertex -> Domain.Vertex
renderVertex strings (WipVertex field_name) =
  Domain.Vertex (renderLabel strings field_name)

data WipVertexLoop
  = WipVertexLoop
      { name :: !(WipLabel)
      , loopVertex :: !(M.Ref (Domain.Vertex))
      }

renderVertexLoop :: Span.RenderedStrings -> WipVertexLoop -> Domain.VertexLoop
renderVertexLoop strings (WipVertexLoop field_name field_loopVertex) =
  Domain.VertexLoop (renderLabel strings field_name) (field_loopVertex)

data WipVertexPoint
  = WipVertexPoint
      { name :: !(WipLabel)
      , vertexGeometry :: !(M.Ref (Domain.Point))
      }

renderVertexPoint :: Span.RenderedStrings -> WipVertexPoint -> Domain.VertexPoint
renderVertexPoint strings (WipVertexPoint field_name field_vertexGeometry) =
  Domain.VertexPoint (renderLabel strings field_name) (field_vertexGeometry)

type WipViewVolume = Domain.ViewVolume
renderViewVolume :: Span.RenderedStrings -> WipViewVolume -> Domain.ViewVolume
renderViewVolume _ value = value

data WipVisualAppearanceRepresentation
  = WipVisualAppearanceRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderVisualAppearanceRepresentation :: Span.RenderedStrings -> WipVisualAppearanceRepresentation -> Domain.VisualAppearanceRepresentation
renderVisualAppearanceRepresentation strings (WipVisualAppearanceRepresentation field_name field_items field_contextOfItems) =
  Domain.VisualAppearanceRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipVolumeMeasureWithUnit
  = WipVolumeMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderVolumeMeasureWithUnit :: Span.RenderedStrings -> WipVolumeMeasureWithUnit -> Domain.VolumeMeasureWithUnit
renderVolumeMeasureWithUnit strings (WipVolumeMeasureWithUnit field_valueComponent field_unitComponent) =
  Domain.VolumeMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipVolumeUnit = Domain.VolumeUnit
renderVolumeUnit :: Span.RenderedStrings -> WipVolumeUnit -> Domain.VolumeUnit
renderVolumeUnit _ value = value

type WipXorExpression = Domain.XorExpression
renderXorExpression :: Span.RenderedStrings -> WipXorExpression -> Domain.XorExpression
renderXorExpression _ value = value

type WipFieldsAbsFunction = Parts.FieldsAbsFunction
renderFieldsAbsFunction :: Span.RenderedStrings -> WipFieldsAbsFunction -> Parts.FieldsAbsFunction
renderFieldsAbsFunction _ value = value

type WipFieldsAcosFunction = Parts.FieldsAcosFunction
renderFieldsAcosFunction :: Span.RenderedStrings -> WipFieldsAcosFunction -> Parts.FieldsAcosFunction
renderFieldsAcosFunction _ value = value

data WipFieldsAction
  = WipFieldsAction
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , chosenMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderFieldsAction :: Span.RenderedStrings -> WipFieldsAction -> Parts.FieldsAction
renderFieldsAction strings (WipFieldsAction field_name field_description field_chosenMethod) =
  Parts.FieldsAction (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_chosenMethod)

type WipFieldsActionAssignment = Parts.FieldsActionAssignment
renderFieldsActionAssignment :: Span.RenderedStrings -> WipFieldsActionAssignment -> Parts.FieldsActionAssignment
renderFieldsActionAssignment _ value = value

data WipFieldsActionDirective
  = WipFieldsActionDirective
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , analysis :: !(WipText)
      , comment :: !(WipText)
      , requests :: !(A.PrimArray (M.Ref (Domain.VersionedActionRequest)))
      }

renderFieldsActionDirective :: Span.RenderedStrings -> WipFieldsActionDirective -> Parts.FieldsActionDirective
renderFieldsActionDirective strings (WipFieldsActionDirective field_name field_description field_analysis field_comment field_requests) =
  Parts.FieldsActionDirective (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderText strings field_analysis) (renderText strings field_comment) (field_requests)

data WipFieldsActionMethod
  = WipFieldsActionMethod
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , consequence :: !(WipText)
      , purpose :: !(WipText)
      }

renderFieldsActionMethod :: Span.RenderedStrings -> WipFieldsActionMethod -> Parts.FieldsActionMethod
renderFieldsActionMethod strings (WipFieldsActionMethod field_name field_description field_consequence field_purpose) =
  Parts.FieldsActionMethod (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (renderText strings field_consequence) (renderText strings field_purpose)

data WipFieldsActionMethodRelationship
  = WipFieldsActionMethodRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingMethod :: !(M.Ref (Domain.ActionMethod))
      , relatedMethod :: !(M.Ref (Domain.ActionMethod))
      }

renderFieldsActionMethodRelationship :: Span.RenderedStrings -> WipFieldsActionMethodRelationship -> Parts.FieldsActionMethodRelationship
renderFieldsActionMethodRelationship strings (WipFieldsActionMethodRelationship field_name field_description field_relatingMethod field_relatedMethod) =
  Parts.FieldsActionMethodRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingMethod) (field_relatedMethod)

data WipFieldsActionProperty
  = WipFieldsActionProperty
      { name :: !(WipLabel)
      , description :: !(WipText)
      , definition :: !(Domain.CharacterizedActionDefinition)
      }

renderFieldsActionProperty :: Span.RenderedStrings -> WipFieldsActionProperty -> Parts.FieldsActionProperty
renderFieldsActionProperty strings (WipFieldsActionProperty field_name field_description field_definition) =
  Parts.FieldsActionProperty (renderLabel strings field_name) (renderText strings field_description) (field_definition)

data WipFieldsActionPropertyRepresentation
  = WipFieldsActionPropertyRepresentation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , property :: !(M.Ref (Domain.ActionProperty))
      , representation :: !(M.Ref (Domain.Representation))
      }

renderFieldsActionPropertyRepresentation :: Span.RenderedStrings -> WipFieldsActionPropertyRepresentation -> Parts.FieldsActionPropertyRepresentation
renderFieldsActionPropertyRepresentation strings (WipFieldsActionPropertyRepresentation field_name field_description field_property field_representation) =
  Parts.FieldsActionPropertyRepresentation (renderLabel strings field_name) (renderText strings field_description) (field_property) (field_representation)

data WipFieldsActionRelationship
  = WipFieldsActionRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingAction :: !(M.Ref (Domain.Action))
      , relatedAction :: !(M.Ref (Domain.Action))
      }

renderFieldsActionRelationship :: Span.RenderedStrings -> WipFieldsActionRelationship -> Parts.FieldsActionRelationship
renderFieldsActionRelationship strings (WipFieldsActionRelationship field_name field_description field_relatingAction field_relatedAction) =
  Parts.FieldsActionRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingAction) (field_relatedAction)

type WipFieldsActionRequestAssignment = Parts.FieldsActionRequestAssignment
renderFieldsActionRequestAssignment :: Span.RenderedStrings -> WipFieldsActionRequestAssignment -> Parts.FieldsActionRequestAssignment
renderFieldsActionRequestAssignment _ value = value

type WipFieldsActionRequestSolution = Parts.FieldsActionRequestSolution
renderFieldsActionRequestSolution :: Span.RenderedStrings -> WipFieldsActionRequestSolution -> Parts.FieldsActionRequestSolution
renderFieldsActionRequestSolution _ value = value

data WipFieldsActionRequestStatus
  = WipFieldsActionRequestStatus
      { status :: !(WipLabel)
      , assignedRequest :: !(M.Ref (Domain.VersionedActionRequest))
      }

renderFieldsActionRequestStatus :: Span.RenderedStrings -> WipFieldsActionRequestStatus -> Parts.FieldsActionRequestStatus
renderFieldsActionRequestStatus strings (WipFieldsActionRequestStatus field_status field_assignedRequest) =
  Parts.FieldsActionRequestStatus (renderLabel strings field_status) (field_assignedRequest)

data WipFieldsActionResource
  = WipFieldsActionResource
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , usage :: !(S.SmallArray (Domain.SupportedItem))
      , kind :: !(M.Ref (Domain.ActionResourceType))
      }

renderFieldsActionResource :: Span.RenderedStrings -> WipFieldsActionResource -> Parts.FieldsActionResource
renderFieldsActionResource strings (WipFieldsActionResource field_name field_description field_usage field_kind) =
  Parts.FieldsActionResource (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_usage) (field_kind)

data WipFieldsActionResourceRequirement
  = WipFieldsActionResourceRequirement
      { name :: !(WipLabel)
      , description :: !(WipText)
      , kind :: !(M.Ref (Domain.ResourceRequirementType))
      , operations :: !(S.SmallArray (Domain.CharacterizedActionDefinition))
      }

renderFieldsActionResourceRequirement :: Span.RenderedStrings -> WipFieldsActionResourceRequirement -> Parts.FieldsActionResourceRequirement
renderFieldsActionResourceRequirement strings (WipFieldsActionResourceRequirement field_name field_description field_kind field_operations) =
  Parts.FieldsActionResourceRequirement (renderLabel strings field_name) (renderText strings field_description) (field_kind) (field_operations)

data WipFieldsActionResourceType
  = WipFieldsActionResourceType
      { name :: !(WipLabel)
      }

renderFieldsActionResourceType :: Span.RenderedStrings -> WipFieldsActionResourceType -> Parts.FieldsActionResourceType
renderFieldsActionResourceType strings (WipFieldsActionResourceType field_name) =
  Parts.FieldsActionResourceType (renderLabel strings field_name)

data WipFieldsActionStatus
  = WipFieldsActionStatus
      { status :: !(WipLabel)
      , assignedAction :: !(M.Ref (Domain.ExecutedAction))
      }

renderFieldsActionStatus :: Span.RenderedStrings -> WipFieldsActionStatus -> Parts.FieldsActionStatus
renderFieldsActionStatus strings (WipFieldsActionStatus field_status field_assignedAction) =
  Parts.FieldsActionStatus (renderLabel strings field_status) (field_assignedAction)

data WipFieldsAddress
  = WipFieldsAddress
      { internalLocation :: !(P.Maybe (WipLabel))
      , streetNumber :: !(P.Maybe (WipLabel))
      , street :: !(P.Maybe (WipLabel))
      , postalBox :: !(P.Maybe (WipLabel))
      , town :: !(P.Maybe (WipLabel))
      , region :: !(P.Maybe (WipLabel))
      , postalCode :: !(P.Maybe (WipLabel))
      , country :: !(P.Maybe (WipLabel))
      , facsimileNumber :: !(P.Maybe (WipLabel))
      , telephoneNumber :: !(P.Maybe (WipLabel))
      , electronicMailAddress :: !(P.Maybe (WipLabel))
      , telexNumber :: !(P.Maybe (WipLabel))
      }

renderFieldsAddress :: Span.RenderedStrings -> WipFieldsAddress -> Parts.FieldsAddress
renderFieldsAddress strings (WipFieldsAddress field_internalLocation field_streetNumber field_street field_postalBox field_town field_region field_postalCode field_country field_facsimileNumber field_telephoneNumber field_electronicMailAddress field_telexNumber) =
  Parts.FieldsAddress (case field_internalLocation of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_streetNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_street of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalBox of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_town of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_region of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_postalCode of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_country of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_facsimileNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telephoneNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_electronicMailAddress of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_telexNumber of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

type WipFieldsAdvancedBrepShapeRepresentation = Parts.FieldsAdvancedBrepShapeRepresentation
renderFieldsAdvancedBrepShapeRepresentation :: Span.RenderedStrings -> WipFieldsAdvancedBrepShapeRepresentation -> Parts.FieldsAdvancedBrepShapeRepresentation
renderFieldsAdvancedBrepShapeRepresentation _ value = value

type WipFieldsAdvancedFace = Parts.FieldsAdvancedFace
renderFieldsAdvancedFace :: Span.RenderedStrings -> WipFieldsAdvancedFace -> Parts.FieldsAdvancedFace
renderFieldsAdvancedFace _ value = value

data WipFieldsAlternateProductRelationship
  = WipFieldsAlternateProductRelationship
      { name :: !(WipLabel)
      , definition :: !(P.Maybe (WipText))
      , alternate :: !(M.Ref (Domain.Product))
      , base :: !(M.Ref (Domain.Product))
      , basis :: !(WipText)
      }

renderFieldsAlternateProductRelationship :: Span.RenderedStrings -> WipFieldsAlternateProductRelationship -> Parts.FieldsAlternateProductRelationship
renderFieldsAlternateProductRelationship strings (WipFieldsAlternateProductRelationship field_name field_definition field_alternate field_base field_basis) =
  Parts.FieldsAlternateProductRelationship (renderLabel strings field_name) (case field_definition of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_alternate) (field_base) (renderText strings field_basis)

type WipFieldsAmountOfSubstanceMeasureWithUnit = Parts.FieldsAmountOfSubstanceMeasureWithUnit
renderFieldsAmountOfSubstanceMeasureWithUnit :: Span.RenderedStrings -> WipFieldsAmountOfSubstanceMeasureWithUnit -> Parts.FieldsAmountOfSubstanceMeasureWithUnit
renderFieldsAmountOfSubstanceMeasureWithUnit _ value = value

type WipFieldsAmountOfSubstanceUnit = Parts.FieldsAmountOfSubstanceUnit
renderFieldsAmountOfSubstanceUnit :: Span.RenderedStrings -> WipFieldsAmountOfSubstanceUnit -> Parts.FieldsAmountOfSubstanceUnit
renderFieldsAmountOfSubstanceUnit _ value = value

type WipFieldsAndExpression = Parts.FieldsAndExpression
renderFieldsAndExpression :: Span.RenderedStrings -> WipFieldsAndExpression -> Parts.FieldsAndExpression
renderFieldsAndExpression _ value = value

type WipFieldsAngularDimension = Parts.FieldsAngularDimension
renderFieldsAngularDimension :: Span.RenderedStrings -> WipFieldsAngularDimension -> Parts.FieldsAngularDimension
renderFieldsAngularDimension _ value = value

type WipFieldsAngularLocation = Parts.FieldsAngularLocation
renderFieldsAngularLocation :: Span.RenderedStrings -> WipFieldsAngularLocation -> Parts.FieldsAngularLocation
renderFieldsAngularLocation _ value = value

type WipFieldsAngularSize = Parts.FieldsAngularSize
renderFieldsAngularSize :: Span.RenderedStrings -> WipFieldsAngularSize -> Parts.FieldsAngularSize
renderFieldsAngularSize _ value = value

type WipFieldsAngularityTolerance = Parts.FieldsAngularityTolerance
renderFieldsAngularityTolerance :: Span.RenderedStrings -> WipFieldsAngularityTolerance -> Parts.FieldsAngularityTolerance
renderFieldsAngularityTolerance _ value = value

type WipFieldsAnnotationCurveOccurrence = Parts.FieldsAnnotationCurveOccurrence
renderFieldsAnnotationCurveOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationCurveOccurrence -> Parts.FieldsAnnotationCurveOccurrence
renderFieldsAnnotationCurveOccurrence _ value = value

type WipFieldsAnnotationFillArea = Parts.FieldsAnnotationFillArea
renderFieldsAnnotationFillArea :: Span.RenderedStrings -> WipFieldsAnnotationFillArea -> Parts.FieldsAnnotationFillArea
renderFieldsAnnotationFillArea _ value = value

type WipFieldsAnnotationFillAreaOccurrence = Parts.FieldsAnnotationFillAreaOccurrence
renderFieldsAnnotationFillAreaOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationFillAreaOccurrence -> Parts.FieldsAnnotationFillAreaOccurrence
renderFieldsAnnotationFillAreaOccurrence _ value = value

type WipFieldsAnnotationOccurrence = Parts.FieldsAnnotationOccurrence
renderFieldsAnnotationOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationOccurrence -> Parts.FieldsAnnotationOccurrence
renderFieldsAnnotationOccurrence _ value = value

type WipFieldsAnnotationOccurrenceAssociativity = Parts.FieldsAnnotationOccurrenceAssociativity
renderFieldsAnnotationOccurrenceAssociativity :: Span.RenderedStrings -> WipFieldsAnnotationOccurrenceAssociativity -> Parts.FieldsAnnotationOccurrenceAssociativity
renderFieldsAnnotationOccurrenceAssociativity _ value = value

data WipFieldsAnnotationOccurrenceRelationship
  = WipFieldsAnnotationOccurrenceRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      , relatedAnnotationOccurrence :: !(M.Ref (Domain.AnnotationOccurrence))
      }

renderFieldsAnnotationOccurrenceRelationship :: Span.RenderedStrings -> WipFieldsAnnotationOccurrenceRelationship -> Parts.FieldsAnnotationOccurrenceRelationship
renderFieldsAnnotationOccurrenceRelationship strings (WipFieldsAnnotationOccurrenceRelationship field_name field_description field_relatingAnnotationOccurrence field_relatedAnnotationOccurrence) =
  Parts.FieldsAnnotationOccurrenceRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingAnnotationOccurrence) (field_relatedAnnotationOccurrence)

type WipFieldsAnnotationPlane = Parts.FieldsAnnotationPlane
renderFieldsAnnotationPlane :: Span.RenderedStrings -> WipFieldsAnnotationPlane -> Parts.FieldsAnnotationPlane
renderFieldsAnnotationPlane _ value = value

type WipFieldsAnnotationSubfigureOccurrence = Parts.FieldsAnnotationSubfigureOccurrence
renderFieldsAnnotationSubfigureOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationSubfigureOccurrence -> Parts.FieldsAnnotationSubfigureOccurrence
renderFieldsAnnotationSubfigureOccurrence _ value = value

type WipFieldsAnnotationSymbol = Parts.FieldsAnnotationSymbol
renderFieldsAnnotationSymbol :: Span.RenderedStrings -> WipFieldsAnnotationSymbol -> Parts.FieldsAnnotationSymbol
renderFieldsAnnotationSymbol _ value = value

type WipFieldsAnnotationSymbolOccurrence = Parts.FieldsAnnotationSymbolOccurrence
renderFieldsAnnotationSymbolOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationSymbolOccurrence -> Parts.FieldsAnnotationSymbolOccurrence
renderFieldsAnnotationSymbolOccurrence _ value = value

type WipFieldsAnnotationText = Parts.FieldsAnnotationText
renderFieldsAnnotationText :: Span.RenderedStrings -> WipFieldsAnnotationText -> Parts.FieldsAnnotationText
renderFieldsAnnotationText _ value = value

data WipFieldsAnnotationTextCharacter
  = WipFieldsAnnotationTextCharacter
      { alignment :: !(WipTextAlignment)
      }

renderFieldsAnnotationTextCharacter :: Span.RenderedStrings -> WipFieldsAnnotationTextCharacter -> Parts.FieldsAnnotationTextCharacter
renderFieldsAnnotationTextCharacter strings (WipFieldsAnnotationTextCharacter field_alignment) =
  Parts.FieldsAnnotationTextCharacter (renderTextAlignment strings field_alignment)

type WipFieldsAnnotationTextOccurrence = Parts.FieldsAnnotationTextOccurrence
renderFieldsAnnotationTextOccurrence :: Span.RenderedStrings -> WipFieldsAnnotationTextOccurrence -> Parts.FieldsAnnotationTextOccurrence
renderFieldsAnnotationTextOccurrence _ value = value

type WipFieldsApex = Parts.FieldsApex
renderFieldsApex :: Span.RenderedStrings -> WipFieldsApex -> Parts.FieldsApex
renderFieldsApex _ value = value

data WipFieldsApplicationContext
  = WipFieldsApplicationContext
      { application :: !(WipLabel)
      }

renderFieldsApplicationContext :: Span.RenderedStrings -> WipFieldsApplicationContext -> Parts.FieldsApplicationContext
renderFieldsApplicationContext strings (WipFieldsApplicationContext field_application) =
  Parts.FieldsApplicationContext (renderLabel strings field_application)

data WipFieldsApplicationContextElement
  = WipFieldsApplicationContextElement
      { name :: !(WipLabel)
      , frameOfReference :: !(M.Ref (Domain.ApplicationContext))
      }

renderFieldsApplicationContextElement :: Span.RenderedStrings -> WipFieldsApplicationContextElement -> Parts.FieldsApplicationContextElement
renderFieldsApplicationContextElement strings (WipFieldsApplicationContextElement field_name field_frameOfReference) =
  Parts.FieldsApplicationContextElement (renderLabel strings field_name) (field_frameOfReference)

data WipFieldsApplicationContextRelationship
  = WipFieldsApplicationContextRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingContext :: !(M.Ref (Domain.ApplicationContext))
      , relatedContext :: !(M.Ref (Domain.ApplicationContext))
      }

renderFieldsApplicationContextRelationship :: Span.RenderedStrings -> WipFieldsApplicationContextRelationship -> Parts.FieldsApplicationContextRelationship
renderFieldsApplicationContextRelationship strings (WipFieldsApplicationContextRelationship field_name field_description field_relatingContext field_relatedContext) =
  Parts.FieldsApplicationContextRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingContext) (field_relatedContext)

data WipFieldsApplicationProtocolDefinition
  = WipFieldsApplicationProtocolDefinition
      { status :: !(WipLabel)
      , applicationInterpretedModelSchemaName :: !(WipLabel)
      , applicationProtocolYear :: !(Domain.YearNumber)
      , application :: !(M.Ref (Domain.ApplicationContext))
      }

renderFieldsApplicationProtocolDefinition :: Span.RenderedStrings -> WipFieldsApplicationProtocolDefinition -> Parts.FieldsApplicationProtocolDefinition
renderFieldsApplicationProtocolDefinition strings (WipFieldsApplicationProtocolDefinition field_status field_applicationInterpretedModelSchemaName field_applicationProtocolYear field_application) =
  Parts.FieldsApplicationProtocolDefinition (renderLabel strings field_status) (renderLabel strings field_applicationInterpretedModelSchemaName) (field_applicationProtocolYear) (field_application)

type WipFieldsAppliedActionAssignment = Parts.FieldsAppliedActionAssignment
renderFieldsAppliedActionAssignment :: Span.RenderedStrings -> WipFieldsAppliedActionAssignment -> Parts.FieldsAppliedActionAssignment
renderFieldsAppliedActionAssignment _ value = value

type WipFieldsAppliedActionRequestAssignment = Parts.FieldsAppliedActionRequestAssignment
renderFieldsAppliedActionRequestAssignment :: Span.RenderedStrings -> WipFieldsAppliedActionRequestAssignment -> Parts.FieldsAppliedActionRequestAssignment
renderFieldsAppliedActionRequestAssignment _ value = value

type WipFieldsAppliedApprovalAssignment = Parts.FieldsAppliedApprovalAssignment
renderFieldsAppliedApprovalAssignment :: Span.RenderedStrings -> WipFieldsAppliedApprovalAssignment -> Parts.FieldsAppliedApprovalAssignment
renderFieldsAppliedApprovalAssignment _ value = value

type WipFieldsAppliedArea = Parts.FieldsAppliedArea
renderFieldsAppliedArea :: Span.RenderedStrings -> WipFieldsAppliedArea -> Parts.FieldsAppliedArea
renderFieldsAppliedArea _ value = value

type WipFieldsAppliedCertificationAssignment = Parts.FieldsAppliedCertificationAssignment
renderFieldsAppliedCertificationAssignment :: Span.RenderedStrings -> WipFieldsAppliedCertificationAssignment -> Parts.FieldsAppliedCertificationAssignment
renderFieldsAppliedCertificationAssignment _ value = value

type WipFieldsAppliedClassificationAssignment = Parts.FieldsAppliedClassificationAssignment
renderFieldsAppliedClassificationAssignment :: Span.RenderedStrings -> WipFieldsAppliedClassificationAssignment -> Parts.FieldsAppliedClassificationAssignment
renderFieldsAppliedClassificationAssignment _ value = value

type WipFieldsAppliedContractAssignment = Parts.FieldsAppliedContractAssignment
renderFieldsAppliedContractAssignment :: Span.RenderedStrings -> WipFieldsAppliedContractAssignment -> Parts.FieldsAppliedContractAssignment
renderFieldsAppliedContractAssignment _ value = value

type WipFieldsAppliedDateAndTimeAssignment = Parts.FieldsAppliedDateAndTimeAssignment
renderFieldsAppliedDateAndTimeAssignment :: Span.RenderedStrings -> WipFieldsAppliedDateAndTimeAssignment -> Parts.FieldsAppliedDateAndTimeAssignment
renderFieldsAppliedDateAndTimeAssignment _ value = value

type WipFieldsAppliedDateAssignment = Parts.FieldsAppliedDateAssignment
renderFieldsAppliedDateAssignment :: Span.RenderedStrings -> WipFieldsAppliedDateAssignment -> Parts.FieldsAppliedDateAssignment
renderFieldsAppliedDateAssignment _ value = value

type WipFieldsAppliedDocumentReference = Parts.FieldsAppliedDocumentReference
renderFieldsAppliedDocumentReference :: Span.RenderedStrings -> WipFieldsAppliedDocumentReference -> Parts.FieldsAppliedDocumentReference
renderFieldsAppliedDocumentReference _ value = value

type WipFieldsAppliedDocumentUsageConstraintAssignment = Parts.FieldsAppliedDocumentUsageConstraintAssignment
renderFieldsAppliedDocumentUsageConstraintAssignment :: Span.RenderedStrings -> WipFieldsAppliedDocumentUsageConstraintAssignment -> Parts.FieldsAppliedDocumentUsageConstraintAssignment
renderFieldsAppliedDocumentUsageConstraintAssignment _ value = value

type WipFieldsAppliedEffectivityAssignment = Parts.FieldsAppliedEffectivityAssignment
renderFieldsAppliedEffectivityAssignment :: Span.RenderedStrings -> WipFieldsAppliedEffectivityAssignment -> Parts.FieldsAppliedEffectivityAssignment
renderFieldsAppliedEffectivityAssignment _ value = value

type WipFieldsAppliedEventOccurrenceAssignment = Parts.FieldsAppliedEventOccurrenceAssignment
renderFieldsAppliedEventOccurrenceAssignment :: Span.RenderedStrings -> WipFieldsAppliedEventOccurrenceAssignment -> Parts.FieldsAppliedEventOccurrenceAssignment
renderFieldsAppliedEventOccurrenceAssignment _ value = value

type WipFieldsAppliedExternalIdentificationAssignment = Parts.FieldsAppliedExternalIdentificationAssignment
renderFieldsAppliedExternalIdentificationAssignment :: Span.RenderedStrings -> WipFieldsAppliedExternalIdentificationAssignment -> Parts.FieldsAppliedExternalIdentificationAssignment
renderFieldsAppliedExternalIdentificationAssignment _ value = value

type WipFieldsAppliedGroupAssignment = Parts.FieldsAppliedGroupAssignment
renderFieldsAppliedGroupAssignment :: Span.RenderedStrings -> WipFieldsAppliedGroupAssignment -> Parts.FieldsAppliedGroupAssignment
renderFieldsAppliedGroupAssignment _ value = value

type WipFieldsAppliedIdentificationAssignment = Parts.FieldsAppliedIdentificationAssignment
renderFieldsAppliedIdentificationAssignment :: Span.RenderedStrings -> WipFieldsAppliedIdentificationAssignment -> Parts.FieldsAppliedIdentificationAssignment
renderFieldsAppliedIdentificationAssignment _ value = value

type WipFieldsAppliedIneffectivityAssignment = Parts.FieldsAppliedIneffectivityAssignment
renderFieldsAppliedIneffectivityAssignment :: Span.RenderedStrings -> WipFieldsAppliedIneffectivityAssignment -> Parts.FieldsAppliedIneffectivityAssignment
renderFieldsAppliedIneffectivityAssignment _ value = value

type WipFieldsAppliedNameAssignment = Parts.FieldsAppliedNameAssignment
renderFieldsAppliedNameAssignment :: Span.RenderedStrings -> WipFieldsAppliedNameAssignment -> Parts.FieldsAppliedNameAssignment
renderFieldsAppliedNameAssignment _ value = value

type WipFieldsAppliedOrganizationAssignment = Parts.FieldsAppliedOrganizationAssignment
renderFieldsAppliedOrganizationAssignment :: Span.RenderedStrings -> WipFieldsAppliedOrganizationAssignment -> Parts.FieldsAppliedOrganizationAssignment
renderFieldsAppliedOrganizationAssignment _ value = value

type WipFieldsAppliedOrganizationalProjectAssignment = Parts.FieldsAppliedOrganizationalProjectAssignment
renderFieldsAppliedOrganizationalProjectAssignment :: Span.RenderedStrings -> WipFieldsAppliedOrganizationalProjectAssignment -> Parts.FieldsAppliedOrganizationalProjectAssignment
renderFieldsAppliedOrganizationalProjectAssignment _ value = value

type WipFieldsAppliedPersonAndOrganizationAssignment = Parts.FieldsAppliedPersonAndOrganizationAssignment
renderFieldsAppliedPersonAndOrganizationAssignment :: Span.RenderedStrings -> WipFieldsAppliedPersonAndOrganizationAssignment -> Parts.FieldsAppliedPersonAndOrganizationAssignment
renderFieldsAppliedPersonAndOrganizationAssignment _ value = value

type WipFieldsAppliedPresentedItem = Parts.FieldsAppliedPresentedItem
renderFieldsAppliedPresentedItem :: Span.RenderedStrings -> WipFieldsAppliedPresentedItem -> Parts.FieldsAppliedPresentedItem
renderFieldsAppliedPresentedItem _ value = value

type WipFieldsAppliedSecurityClassificationAssignment = Parts.FieldsAppliedSecurityClassificationAssignment
renderFieldsAppliedSecurityClassificationAssignment :: Span.RenderedStrings -> WipFieldsAppliedSecurityClassificationAssignment -> Parts.FieldsAppliedSecurityClassificationAssignment
renderFieldsAppliedSecurityClassificationAssignment _ value = value

type WipFieldsAppliedTimeIntervalAssignment = Parts.FieldsAppliedTimeIntervalAssignment
renderFieldsAppliedTimeIntervalAssignment :: Span.RenderedStrings -> WipFieldsAppliedTimeIntervalAssignment -> Parts.FieldsAppliedTimeIntervalAssignment
renderFieldsAppliedTimeIntervalAssignment _ value = value

data WipFieldsApproval
  = WipFieldsApproval
      { status :: !(M.Ref (Domain.ApprovalStatus))
      , level :: !(WipLabel)
      }

renderFieldsApproval :: Span.RenderedStrings -> WipFieldsApproval -> Parts.FieldsApproval
renderFieldsApproval strings (WipFieldsApproval field_status field_level) =
  Parts.FieldsApproval (field_status) (renderLabel strings field_level)

type WipFieldsApprovalAssignment = Parts.FieldsApprovalAssignment
renderFieldsApprovalAssignment :: Span.RenderedStrings -> WipFieldsApprovalAssignment -> Parts.FieldsApprovalAssignment
renderFieldsApprovalAssignment _ value = value

type WipFieldsApprovalDateTime = Parts.FieldsApprovalDateTime
renderFieldsApprovalDateTime :: Span.RenderedStrings -> WipFieldsApprovalDateTime -> Parts.FieldsApprovalDateTime
renderFieldsApprovalDateTime _ value = value

type WipFieldsApprovalPersonOrganization = Parts.FieldsApprovalPersonOrganization
renderFieldsApprovalPersonOrganization :: Span.RenderedStrings -> WipFieldsApprovalPersonOrganization -> Parts.FieldsApprovalPersonOrganization
renderFieldsApprovalPersonOrganization _ value = value

data WipFieldsApprovalRelationship
  = WipFieldsApprovalRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingApproval :: !(M.Ref (Domain.Approval))
      , relatedApproval :: !(M.Ref (Domain.Approval))
      }

renderFieldsApprovalRelationship :: Span.RenderedStrings -> WipFieldsApprovalRelationship -> Parts.FieldsApprovalRelationship
renderFieldsApprovalRelationship strings (WipFieldsApprovalRelationship field_name field_description field_relatingApproval field_relatedApproval) =
  Parts.FieldsApprovalRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingApproval) (field_relatedApproval)

data WipFieldsApprovalRole
  = WipFieldsApprovalRole
      { role_ :: !(WipLabel)
      }

renderFieldsApprovalRole :: Span.RenderedStrings -> WipFieldsApprovalRole -> Parts.FieldsApprovalRole
renderFieldsApprovalRole strings (WipFieldsApprovalRole field_role_) =
  Parts.FieldsApprovalRole (renderLabel strings field_role_)

data WipFieldsApprovalStatus
  = WipFieldsApprovalStatus
      { name :: !(WipLabel)
      }

renderFieldsApprovalStatus :: Span.RenderedStrings -> WipFieldsApprovalStatus -> Parts.FieldsApprovalStatus
renderFieldsApprovalStatus strings (WipFieldsApprovalStatus field_name) =
  Parts.FieldsApprovalStatus (renderLabel strings field_name)

type WipFieldsApproximationTolerance = Parts.FieldsApproximationTolerance
renderFieldsApproximationTolerance :: Span.RenderedStrings -> WipFieldsApproximationTolerance -> Parts.FieldsApproximationTolerance
renderFieldsApproximationTolerance _ value = value

type WipFieldsApproximationToleranceDeviation = Parts.FieldsApproximationToleranceDeviation
renderFieldsApproximationToleranceDeviation :: Span.RenderedStrings -> WipFieldsApproximationToleranceDeviation -> Parts.FieldsApproximationToleranceDeviation
renderFieldsApproximationToleranceDeviation _ value = value

type WipFieldsApproximationToleranceParameter = Parts.FieldsApproximationToleranceParameter
renderFieldsApproximationToleranceParameter :: Span.RenderedStrings -> WipFieldsApproximationToleranceParameter -> Parts.FieldsApproximationToleranceParameter
renderFieldsApproximationToleranceParameter _ value = value

type WipFieldsAreaInSet = Parts.FieldsAreaInSet
renderFieldsAreaInSet :: Span.RenderedStrings -> WipFieldsAreaInSet -> Parts.FieldsAreaInSet
renderFieldsAreaInSet _ value = value

type WipFieldsAreaMeasureWithUnit = Parts.FieldsAreaMeasureWithUnit
renderFieldsAreaMeasureWithUnit :: Span.RenderedStrings -> WipFieldsAreaMeasureWithUnit -> Parts.FieldsAreaMeasureWithUnit
renderFieldsAreaMeasureWithUnit _ value = value

type WipFieldsAreaUnit = Parts.FieldsAreaUnit
renderFieldsAreaUnit :: Span.RenderedStrings -> WipFieldsAreaUnit -> Parts.FieldsAreaUnit
renderFieldsAreaUnit _ value = value

type WipFieldsAsinFunction = Parts.FieldsAsinFunction
renderFieldsAsinFunction :: Span.RenderedStrings -> WipFieldsAsinFunction -> Parts.FieldsAsinFunction
renderFieldsAsinFunction _ value = value

data WipFieldsAssemblyComponentUsage
  = WipFieldsAssemblyComponentUsage
      { referenceDesignator :: !(P.Maybe (WipIdentifier))
      }

renderFieldsAssemblyComponentUsage :: Span.RenderedStrings -> WipFieldsAssemblyComponentUsage -> Parts.FieldsAssemblyComponentUsage
renderFieldsAssemblyComponentUsage strings (WipFieldsAssemblyComponentUsage field_referenceDesignator) =
  Parts.FieldsAssemblyComponentUsage (case field_referenceDesignator of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipFieldsAssemblyComponentUsageSubstitute
  = WipFieldsAssemblyComponentUsageSubstitute
      { name :: !(WipLabel)
      , definition :: !(P.Maybe (WipText))
      , base :: !(M.Ref (Domain.AssemblyComponentUsage))
      , substitute :: !(M.Ref (Domain.AssemblyComponentUsage))
      }

renderFieldsAssemblyComponentUsageSubstitute :: Span.RenderedStrings -> WipFieldsAssemblyComponentUsageSubstitute -> Parts.FieldsAssemblyComponentUsageSubstitute
renderFieldsAssemblyComponentUsageSubstitute strings (WipFieldsAssemblyComponentUsageSubstitute field_name field_definition field_base field_substitute) =
  Parts.FieldsAssemblyComponentUsageSubstitute (renderLabel strings field_name) (case field_definition of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_base) (field_substitute)

type WipFieldsAtanFunction = Parts.FieldsAtanFunction
renderFieldsAtanFunction :: Span.RenderedStrings -> WipFieldsAtanFunction -> Parts.FieldsAtanFunction
renderFieldsAtanFunction _ value = value

data WipFieldsAttributeClassificationAssignment
  = WipFieldsAttributeClassificationAssignment
      { assignedClass :: !(M.Ref (Domain.Group))
      , attributeName :: !(WipLabel)
      , role_ :: !(M.Ref (Domain.ClassificationRole))
      }

renderFieldsAttributeClassificationAssignment :: Span.RenderedStrings -> WipFieldsAttributeClassificationAssignment -> Parts.FieldsAttributeClassificationAssignment
renderFieldsAttributeClassificationAssignment strings (WipFieldsAttributeClassificationAssignment field_assignedClass field_attributeName field_role_) =
  Parts.FieldsAttributeClassificationAssignment (field_assignedClass) (renderLabel strings field_attributeName) (field_role_)

type WipFieldsAttributeLanguageAssignment = Parts.FieldsAttributeLanguageAssignment
renderFieldsAttributeLanguageAssignment :: Span.RenderedStrings -> WipFieldsAttributeLanguageAssignment -> Parts.FieldsAttributeLanguageAssignment
renderFieldsAttributeLanguageAssignment _ value = value

data WipFieldsAttributeValueAssignment
  = WipFieldsAttributeValueAssignment
      { attributeName :: !(WipLabel)
      , attributeValue :: !(WipAttributeType)
      , role_ :: !(M.Ref (Domain.AttributeValueRole))
      }

renderFieldsAttributeValueAssignment :: Span.RenderedStrings -> WipFieldsAttributeValueAssignment -> Parts.FieldsAttributeValueAssignment
renderFieldsAttributeValueAssignment strings (WipFieldsAttributeValueAssignment field_attributeName field_attributeValue field_role_) =
  Parts.FieldsAttributeValueAssignment (renderLabel strings field_attributeName) (renderAttributeType strings field_attributeValue) (field_role_)

data WipFieldsAttributeValueRole
  = WipFieldsAttributeValueRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsAttributeValueRole :: Span.RenderedStrings -> WipFieldsAttributeValueRole -> Parts.FieldsAttributeValueRole
renderFieldsAttributeValueRole strings (WipFieldsAttributeValueRole field_name field_description) =
  Parts.FieldsAttributeValueRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsAxis1Placement = Parts.FieldsAxis1Placement
renderFieldsAxis1Placement :: Span.RenderedStrings -> WipFieldsAxis1Placement -> Parts.FieldsAxis1Placement
renderFieldsAxis1Placement _ value = value

type WipFieldsAxis2Placement2D = Parts.FieldsAxis2Placement2D
renderFieldsAxis2Placement2D :: Span.RenderedStrings -> WipFieldsAxis2Placement2D -> Parts.FieldsAxis2Placement2D
renderFieldsAxis2Placement2D _ value = value

type WipFieldsAxis2Placement3D = Parts.FieldsAxis2Placement3D
renderFieldsAxis2Placement3D :: Span.RenderedStrings -> WipFieldsAxis2Placement3D -> Parts.FieldsAxis2Placement3D
renderFieldsAxis2Placement3D _ value = value

type WipFieldsBSplineCurve = Parts.FieldsBSplineCurve
renderFieldsBSplineCurve :: Span.RenderedStrings -> WipFieldsBSplineCurve -> Parts.FieldsBSplineCurve
renderFieldsBSplineCurve _ value = value

type WipFieldsBSplineCurveWithKnots = Parts.FieldsBSplineCurveWithKnots
renderFieldsBSplineCurveWithKnots :: Span.RenderedStrings -> WipFieldsBSplineCurveWithKnots -> Parts.FieldsBSplineCurveWithKnots
renderFieldsBSplineCurveWithKnots _ value = value

type WipFieldsBSplineSurface = Parts.FieldsBSplineSurface
renderFieldsBSplineSurface :: Span.RenderedStrings -> WipFieldsBSplineSurface -> Parts.FieldsBSplineSurface
renderFieldsBSplineSurface _ value = value

type WipFieldsBSplineSurfaceWithKnots = Parts.FieldsBSplineSurfaceWithKnots
renderFieldsBSplineSurfaceWithKnots :: Span.RenderedStrings -> WipFieldsBSplineSurfaceWithKnots -> Parts.FieldsBSplineSurfaceWithKnots
renderFieldsBSplineSurfaceWithKnots _ value = value

type WipFieldsBackgroundColour = Parts.FieldsBackgroundColour
renderFieldsBackgroundColour :: Span.RenderedStrings -> WipFieldsBackgroundColour -> Parts.FieldsBackgroundColour
renderFieldsBackgroundColour _ value = value

type WipFieldsBarringHole = Parts.FieldsBarringHole
renderFieldsBarringHole :: Span.RenderedStrings -> WipFieldsBarringHole -> Parts.FieldsBarringHole
renderFieldsBarringHole _ value = value

type WipFieldsBead = Parts.FieldsBead
renderFieldsBead :: Span.RenderedStrings -> WipFieldsBead -> Parts.FieldsBead
renderFieldsBead _ value = value

type WipFieldsBeadEnd = Parts.FieldsBeadEnd
renderFieldsBeadEnd :: Span.RenderedStrings -> WipFieldsBeadEnd -> Parts.FieldsBeadEnd
renderFieldsBeadEnd _ value = value

type WipFieldsBezierCurve = Parts.FieldsBezierCurve
renderFieldsBezierCurve :: Span.RenderedStrings -> WipFieldsBezierCurve -> Parts.FieldsBezierCurve
renderFieldsBezierCurve _ value = value

type WipFieldsBezierSurface = Parts.FieldsBezierSurface
renderFieldsBezierSurface :: Span.RenderedStrings -> WipFieldsBezierSurface -> Parts.FieldsBezierSurface
renderFieldsBezierSurface _ value = value

type WipFieldsBinaryBooleanExpression = Parts.FieldsBinaryBooleanExpression
renderFieldsBinaryBooleanExpression :: Span.RenderedStrings -> WipFieldsBinaryBooleanExpression -> Parts.FieldsBinaryBooleanExpression
renderFieldsBinaryBooleanExpression _ value = value

type WipFieldsBinaryFunctionCall = Parts.FieldsBinaryFunctionCall
renderFieldsBinaryFunctionCall :: Span.RenderedStrings -> WipFieldsBinaryFunctionCall -> Parts.FieldsBinaryFunctionCall
renderFieldsBinaryFunctionCall _ value = value

type WipFieldsBinaryGenericExpression = Parts.FieldsBinaryGenericExpression
renderFieldsBinaryGenericExpression :: Span.RenderedStrings -> WipFieldsBinaryGenericExpression -> Parts.FieldsBinaryGenericExpression
renderFieldsBinaryGenericExpression _ value = value

type WipFieldsBinaryNumericExpression = Parts.FieldsBinaryNumericExpression
renderFieldsBinaryNumericExpression :: Span.RenderedStrings -> WipFieldsBinaryNumericExpression -> Parts.FieldsBinaryNumericExpression
renderFieldsBinaryNumericExpression _ value = value

type WipFieldsBlock = Parts.FieldsBlock
renderFieldsBlock :: Span.RenderedStrings -> WipFieldsBlock -> Parts.FieldsBlock
renderFieldsBlock _ value = value

type WipFieldsBooleanDefinedFunction = Parts.FieldsBooleanDefinedFunction
renderFieldsBooleanDefinedFunction :: Span.RenderedStrings -> WipFieldsBooleanDefinedFunction -> Parts.FieldsBooleanDefinedFunction
renderFieldsBooleanDefinedFunction _ value = value

type WipFieldsBooleanExpression = Parts.FieldsBooleanExpression
renderFieldsBooleanExpression :: Span.RenderedStrings -> WipFieldsBooleanExpression -> Parts.FieldsBooleanExpression
renderFieldsBooleanExpression _ value = value

type WipFieldsBooleanLiteral = Parts.FieldsBooleanLiteral
renderFieldsBooleanLiteral :: Span.RenderedStrings -> WipFieldsBooleanLiteral -> Parts.FieldsBooleanLiteral
renderFieldsBooleanLiteral _ value = value

type WipFieldsBooleanResult = Parts.FieldsBooleanResult
renderFieldsBooleanResult :: Span.RenderedStrings -> WipFieldsBooleanResult -> Parts.FieldsBooleanResult
renderFieldsBooleanResult _ value = value

type WipFieldsBooleanVariable = Parts.FieldsBooleanVariable
renderFieldsBooleanVariable :: Span.RenderedStrings -> WipFieldsBooleanVariable -> Parts.FieldsBooleanVariable
renderFieldsBooleanVariable _ value = value

type WipFieldsBoss = Parts.FieldsBoss
renderFieldsBoss :: Span.RenderedStrings -> WipFieldsBoss -> Parts.FieldsBoss
renderFieldsBoss _ value = value

type WipFieldsBossTop = Parts.FieldsBossTop
renderFieldsBossTop :: Span.RenderedStrings -> WipFieldsBossTop -> Parts.FieldsBossTop
renderFieldsBossTop _ value = value

type WipFieldsBoundaryCurve = Parts.FieldsBoundaryCurve
renderFieldsBoundaryCurve :: Span.RenderedStrings -> WipFieldsBoundaryCurve -> Parts.FieldsBoundaryCurve
renderFieldsBoundaryCurve _ value = value

type WipFieldsBoundedCurve = Parts.FieldsBoundedCurve
renderFieldsBoundedCurve :: Span.RenderedStrings -> WipFieldsBoundedCurve -> Parts.FieldsBoundedCurve
renderFieldsBoundedCurve _ value = value

type WipFieldsBoundedPcurve = Parts.FieldsBoundedPcurve
renderFieldsBoundedPcurve :: Span.RenderedStrings -> WipFieldsBoundedPcurve -> Parts.FieldsBoundedPcurve
renderFieldsBoundedPcurve _ value = value

type WipFieldsBoundedSurface = Parts.FieldsBoundedSurface
renderFieldsBoundedSurface :: Span.RenderedStrings -> WipFieldsBoundedSurface -> Parts.FieldsBoundedSurface
renderFieldsBoundedSurface _ value = value

type WipFieldsBoundedSurfaceCurve = Parts.FieldsBoundedSurfaceCurve
renderFieldsBoundedSurfaceCurve :: Span.RenderedStrings -> WipFieldsBoundedSurfaceCurve -> Parts.FieldsBoundedSurfaceCurve
renderFieldsBoundedSurfaceCurve _ value = value

type WipFieldsBoxDomain = Parts.FieldsBoxDomain
renderFieldsBoxDomain :: Span.RenderedStrings -> WipFieldsBoxDomain -> Parts.FieldsBoxDomain
renderFieldsBoxDomain _ value = value

type WipFieldsBoxedHalfSpace = Parts.FieldsBoxedHalfSpace
renderFieldsBoxedHalfSpace :: Span.RenderedStrings -> WipFieldsBoxedHalfSpace -> Parts.FieldsBoxedHalfSpace
renderFieldsBoxedHalfSpace _ value = value

type WipFieldsBrepWithVoids = Parts.FieldsBrepWithVoids
renderFieldsBrepWithVoids :: Span.RenderedStrings -> WipFieldsBrepWithVoids -> Parts.FieldsBrepWithVoids
renderFieldsBrepWithVoids _ value = value

type WipFieldsCalendarDate = Parts.FieldsCalendarDate
renderFieldsCalendarDate :: Span.RenderedStrings -> WipFieldsCalendarDate -> Parts.FieldsCalendarDate
renderFieldsCalendarDate _ value = value

type WipFieldsCameraImage = Parts.FieldsCameraImage
renderFieldsCameraImage :: Span.RenderedStrings -> WipFieldsCameraImage -> Parts.FieldsCameraImage
renderFieldsCameraImage _ value = value

type WipFieldsCameraImage2DWithScale = Parts.FieldsCameraImage2DWithScale
renderFieldsCameraImage2DWithScale :: Span.RenderedStrings -> WipFieldsCameraImage2DWithScale -> Parts.FieldsCameraImage2DWithScale
renderFieldsCameraImage2DWithScale _ value = value

type WipFieldsCameraImage3DWithScale = Parts.FieldsCameraImage3DWithScale
renderFieldsCameraImage3DWithScale :: Span.RenderedStrings -> WipFieldsCameraImage3DWithScale -> Parts.FieldsCameraImage3DWithScale
renderFieldsCameraImage3DWithScale _ value = value

type WipFieldsCameraModel = Parts.FieldsCameraModel
renderFieldsCameraModel :: Span.RenderedStrings -> WipFieldsCameraModel -> Parts.FieldsCameraModel
renderFieldsCameraModel _ value = value

type WipFieldsCameraModelD2 = Parts.FieldsCameraModelD2
renderFieldsCameraModelD2 :: Span.RenderedStrings -> WipFieldsCameraModelD2 -> Parts.FieldsCameraModelD2
renderFieldsCameraModelD2 _ value = value

type WipFieldsCameraModelD3 = Parts.FieldsCameraModelD3
renderFieldsCameraModelD3 :: Span.RenderedStrings -> WipFieldsCameraModelD3 -> Parts.FieldsCameraModelD3
renderFieldsCameraModelD3 _ value = value

type WipFieldsCameraModelD3WithHlhsr = Parts.FieldsCameraModelD3WithHlhsr
renderFieldsCameraModelD3WithHlhsr :: Span.RenderedStrings -> WipFieldsCameraModelD3WithHlhsr -> Parts.FieldsCameraModelD3WithHlhsr
renderFieldsCameraModelD3WithHlhsr _ value = value

type WipFieldsCameraUsage = Parts.FieldsCameraUsage
renderFieldsCameraUsage :: Span.RenderedStrings -> WipFieldsCameraUsage -> Parts.FieldsCameraUsage
renderFieldsCameraUsage _ value = value

type WipFieldsCartesianPoint = Parts.FieldsCartesianPoint
renderFieldsCartesianPoint :: Span.RenderedStrings -> WipFieldsCartesianPoint -> Parts.FieldsCartesianPoint
renderFieldsCartesianPoint _ value = value

type WipFieldsCartesianTransformationOperator = Parts.FieldsCartesianTransformationOperator
renderFieldsCartesianTransformationOperator :: Span.RenderedStrings -> WipFieldsCartesianTransformationOperator -> Parts.FieldsCartesianTransformationOperator
renderFieldsCartesianTransformationOperator _ value = value

type WipFieldsCartesianTransformationOperator2D = Parts.FieldsCartesianTransformationOperator2D
renderFieldsCartesianTransformationOperator2D :: Span.RenderedStrings -> WipFieldsCartesianTransformationOperator2D -> Parts.FieldsCartesianTransformationOperator2D
renderFieldsCartesianTransformationOperator2D _ value = value

type WipFieldsCartesianTransformationOperator3D = Parts.FieldsCartesianTransformationOperator3D
renderFieldsCartesianTransformationOperator3D :: Span.RenderedStrings -> WipFieldsCartesianTransformationOperator3D -> Parts.FieldsCartesianTransformationOperator3D
renderFieldsCartesianTransformationOperator3D _ value = value

type WipFieldsCelsiusTemperatureMeasureWithUnit = Parts.FieldsCelsiusTemperatureMeasureWithUnit
renderFieldsCelsiusTemperatureMeasureWithUnit :: Span.RenderedStrings -> WipFieldsCelsiusTemperatureMeasureWithUnit -> Parts.FieldsCelsiusTemperatureMeasureWithUnit
renderFieldsCelsiusTemperatureMeasureWithUnit _ value = value

type WipFieldsCentreOfSymmetry = Parts.FieldsCentreOfSymmetry
renderFieldsCentreOfSymmetry :: Span.RenderedStrings -> WipFieldsCentreOfSymmetry -> Parts.FieldsCentreOfSymmetry
renderFieldsCentreOfSymmetry _ value = value

data WipFieldsCertification
  = WipFieldsCertification
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , kind :: !(M.Ref (Domain.CertificationType))
      }

renderFieldsCertification :: Span.RenderedStrings -> WipFieldsCertification -> Parts.FieldsCertification
renderFieldsCertification strings (WipFieldsCertification field_name field_purpose field_kind) =
  Parts.FieldsCertification (renderLabel strings field_name) (renderText strings field_purpose) (field_kind)

type WipFieldsCertificationAssignment = Parts.FieldsCertificationAssignment
renderFieldsCertificationAssignment :: Span.RenderedStrings -> WipFieldsCertificationAssignment -> Parts.FieldsCertificationAssignment
renderFieldsCertificationAssignment _ value = value

data WipFieldsCertificationType
  = WipFieldsCertificationType
      { description :: !(WipLabel)
      }

renderFieldsCertificationType :: Span.RenderedStrings -> WipFieldsCertificationType -> Parts.FieldsCertificationType
renderFieldsCertificationType strings (WipFieldsCertificationType field_description) =
  Parts.FieldsCertificationType (renderLabel strings field_description)

type WipFieldsChamfer = Parts.FieldsChamfer
renderFieldsChamfer :: Span.RenderedStrings -> WipFieldsChamfer -> Parts.FieldsChamfer
renderFieldsChamfer _ value = value

type WipFieldsChamferOffset = Parts.FieldsChamferOffset
renderFieldsChamferOffset :: Span.RenderedStrings -> WipFieldsChamferOffset -> Parts.FieldsChamferOffset
renderFieldsChamferOffset _ value = value

type WipFieldsCharacterGlyphSymbol = Parts.FieldsCharacterGlyphSymbol
renderFieldsCharacterGlyphSymbol :: Span.RenderedStrings -> WipFieldsCharacterGlyphSymbol -> Parts.FieldsCharacterGlyphSymbol
renderFieldsCharacterGlyphSymbol _ value = value

type WipFieldsCharacterizedClass = Parts.FieldsCharacterizedClass
renderFieldsCharacterizedClass :: Span.RenderedStrings -> WipFieldsCharacterizedClass -> Parts.FieldsCharacterizedClass
renderFieldsCharacterizedClass _ value = value

data WipFieldsCharacterizedObject
  = WipFieldsCharacterizedObject
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsCharacterizedObject :: Span.RenderedStrings -> WipFieldsCharacterizedObject -> Parts.FieldsCharacterizedObject
renderFieldsCharacterizedObject strings (WipFieldsCharacterizedObject field_name field_description) =
  Parts.FieldsCharacterizedObject (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsCircle = Parts.FieldsCircle
renderFieldsCircle :: Span.RenderedStrings -> WipFieldsCircle -> Parts.FieldsCircle
renderFieldsCircle _ value = value

type WipFieldsCircularClosedProfile = Parts.FieldsCircularClosedProfile
renderFieldsCircularClosedProfile :: Span.RenderedStrings -> WipFieldsCircularClosedProfile -> Parts.FieldsCircularClosedProfile
renderFieldsCircularClosedProfile _ value = value

type WipFieldsCircularPattern = Parts.FieldsCircularPattern
renderFieldsCircularPattern :: Span.RenderedStrings -> WipFieldsCircularPattern -> Parts.FieldsCircularPattern
renderFieldsCircularPattern _ value = value

type WipFieldsCircularRunoutTolerance = Parts.FieldsCircularRunoutTolerance
renderFieldsCircularRunoutTolerance :: Span.RenderedStrings -> WipFieldsCircularRunoutTolerance -> Parts.FieldsCircularRunoutTolerance
renderFieldsCircularRunoutTolerance _ value = value

type WipFieldsClass = Parts.FieldsClass
renderFieldsClass :: Span.RenderedStrings -> WipFieldsClass -> Parts.FieldsClass
renderFieldsClass _ value = value

type WipFieldsClassSystem = Parts.FieldsClassSystem
renderFieldsClassSystem :: Span.RenderedStrings -> WipFieldsClassSystem -> Parts.FieldsClassSystem
renderFieldsClassSystem _ value = value

type WipFieldsClassUsageEffectivityContextAssignment = Parts.FieldsClassUsageEffectivityContextAssignment
renderFieldsClassUsageEffectivityContextAssignment :: Span.RenderedStrings -> WipFieldsClassUsageEffectivityContextAssignment -> Parts.FieldsClassUsageEffectivityContextAssignment
renderFieldsClassUsageEffectivityContextAssignment _ value = value

type WipFieldsClassificationAssignment = Parts.FieldsClassificationAssignment
renderFieldsClassificationAssignment :: Span.RenderedStrings -> WipFieldsClassificationAssignment -> Parts.FieldsClassificationAssignment
renderFieldsClassificationAssignment _ value = value

data WipFieldsClassificationRole
  = WipFieldsClassificationRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsClassificationRole :: Span.RenderedStrings -> WipFieldsClassificationRole -> Parts.FieldsClassificationRole
renderFieldsClassificationRole strings (WipFieldsClassificationRole field_name field_description) =
  Parts.FieldsClassificationRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsClosedPathProfile = Parts.FieldsClosedPathProfile
renderFieldsClosedPathProfile :: Span.RenderedStrings -> WipFieldsClosedPathProfile -> Parts.FieldsClosedPathProfile
renderFieldsClosedPathProfile _ value = value

type WipFieldsClosedShell = Parts.FieldsClosedShell
renderFieldsClosedShell :: Span.RenderedStrings -> WipFieldsClosedShell -> Parts.FieldsClosedShell
renderFieldsClosedShell _ value = value

type WipFieldsCoaxialityTolerance = Parts.FieldsCoaxialityTolerance
renderFieldsCoaxialityTolerance :: Span.RenderedStrings -> WipFieldsCoaxialityTolerance -> Parts.FieldsCoaxialityTolerance
renderFieldsCoaxialityTolerance _ value = value

type WipFieldsColour = Parts.FieldsColour
renderFieldsColour :: Span.RenderedStrings -> WipFieldsColour -> Parts.FieldsColour
renderFieldsColour _ value = value

type WipFieldsColourRgb = Parts.FieldsColourRgb
renderFieldsColourRgb :: Span.RenderedStrings -> WipFieldsColourRgb -> Parts.FieldsColourRgb
renderFieldsColourRgb _ value = value

data WipFieldsColourSpecification
  = WipFieldsColourSpecification
      { name :: !(WipLabel)
      }

renderFieldsColourSpecification :: Span.RenderedStrings -> WipFieldsColourSpecification -> Parts.FieldsColourSpecification
renderFieldsColourSpecification strings (WipFieldsColourSpecification field_name) =
  Parts.FieldsColourSpecification (renderLabel strings field_name)

type WipFieldsCommonDatum = Parts.FieldsCommonDatum
renderFieldsCommonDatum :: Span.RenderedStrings -> WipFieldsCommonDatum -> Parts.FieldsCommonDatum
renderFieldsCommonDatum _ value = value

type WipFieldsComparisonEqual = Parts.FieldsComparisonEqual
renderFieldsComparisonEqual :: Span.RenderedStrings -> WipFieldsComparisonEqual -> Parts.FieldsComparisonEqual
renderFieldsComparisonEqual _ value = value

type WipFieldsComparisonExpression = Parts.FieldsComparisonExpression
renderFieldsComparisonExpression :: Span.RenderedStrings -> WipFieldsComparisonExpression -> Parts.FieldsComparisonExpression
renderFieldsComparisonExpression _ value = value

type WipFieldsComparisonGreater = Parts.FieldsComparisonGreater
renderFieldsComparisonGreater :: Span.RenderedStrings -> WipFieldsComparisonGreater -> Parts.FieldsComparisonGreater
renderFieldsComparisonGreater _ value = value

type WipFieldsComparisonGreaterEqual = Parts.FieldsComparisonGreaterEqual
renderFieldsComparisonGreaterEqual :: Span.RenderedStrings -> WipFieldsComparisonGreaterEqual -> Parts.FieldsComparisonGreaterEqual
renderFieldsComparisonGreaterEqual _ value = value

type WipFieldsComparisonLess = Parts.FieldsComparisonLess
renderFieldsComparisonLess :: Span.RenderedStrings -> WipFieldsComparisonLess -> Parts.FieldsComparisonLess
renderFieldsComparisonLess _ value = value

type WipFieldsComparisonLessEqual = Parts.FieldsComparisonLessEqual
renderFieldsComparisonLessEqual :: Span.RenderedStrings -> WipFieldsComparisonLessEqual -> Parts.FieldsComparisonLessEqual
renderFieldsComparisonLessEqual _ value = value

type WipFieldsComparisonNotEqual = Parts.FieldsComparisonNotEqual
renderFieldsComparisonNotEqual :: Span.RenderedStrings -> WipFieldsComparisonNotEqual -> Parts.FieldsComparisonNotEqual
renderFieldsComparisonNotEqual _ value = value

type WipFieldsCompositeCurve = Parts.FieldsCompositeCurve
renderFieldsCompositeCurve :: Span.RenderedStrings -> WipFieldsCompositeCurve -> Parts.FieldsCompositeCurve
renderFieldsCompositeCurve _ value = value

type WipFieldsCompositeCurveOnSurface = Parts.FieldsCompositeCurveOnSurface
renderFieldsCompositeCurveOnSurface :: Span.RenderedStrings -> WipFieldsCompositeCurveOnSurface -> Parts.FieldsCompositeCurveOnSurface
renderFieldsCompositeCurveOnSurface _ value = value

type WipFieldsCompositeCurveSegment = Parts.FieldsCompositeCurveSegment
renderFieldsCompositeCurveSegment :: Span.RenderedStrings -> WipFieldsCompositeCurveSegment -> Parts.FieldsCompositeCurveSegment
renderFieldsCompositeCurveSegment _ value = value

type WipFieldsCompositeHole = Parts.FieldsCompositeHole
renderFieldsCompositeHole :: Span.RenderedStrings -> WipFieldsCompositeHole -> Parts.FieldsCompositeHole
renderFieldsCompositeHole _ value = value

type WipFieldsCompositeShapeAspect = Parts.FieldsCompositeShapeAspect
renderFieldsCompositeShapeAspect :: Span.RenderedStrings -> WipFieldsCompositeShapeAspect -> Parts.FieldsCompositeShapeAspect
renderFieldsCompositeShapeAspect _ value = value

type WipFieldsCompositeText = Parts.FieldsCompositeText
renderFieldsCompositeText :: Span.RenderedStrings -> WipFieldsCompositeText -> Parts.FieldsCompositeText
renderFieldsCompositeText _ value = value

type WipFieldsCompositeTextWithAssociatedCurves = Parts.FieldsCompositeTextWithAssociatedCurves
renderFieldsCompositeTextWithAssociatedCurves :: Span.RenderedStrings -> WipFieldsCompositeTextWithAssociatedCurves -> Parts.FieldsCompositeTextWithAssociatedCurves
renderFieldsCompositeTextWithAssociatedCurves _ value = value

type WipFieldsCompositeTextWithBlankingBox = Parts.FieldsCompositeTextWithBlankingBox
renderFieldsCompositeTextWithBlankingBox :: Span.RenderedStrings -> WipFieldsCompositeTextWithBlankingBox -> Parts.FieldsCompositeTextWithBlankingBox
renderFieldsCompositeTextWithBlankingBox _ value = value

type WipFieldsCompositeTextWithExtent = Parts.FieldsCompositeTextWithExtent
renderFieldsCompositeTextWithExtent :: Span.RenderedStrings -> WipFieldsCompositeTextWithExtent -> Parts.FieldsCompositeTextWithExtent
renderFieldsCompositeTextWithExtent _ value = value

type WipFieldsCompoundFeature = Parts.FieldsCompoundFeature
renderFieldsCompoundFeature :: Span.RenderedStrings -> WipFieldsCompoundFeature -> Parts.FieldsCompoundFeature
renderFieldsCompoundFeature _ value = value

type WipFieldsCompoundRepresentationItem = Parts.FieldsCompoundRepresentationItem
renderFieldsCompoundRepresentationItem :: Span.RenderedStrings -> WipFieldsCompoundRepresentationItem -> Parts.FieldsCompoundRepresentationItem
renderFieldsCompoundRepresentationItem _ value = value

type WipFieldsCompoundShapeRepresentation = Parts.FieldsCompoundShapeRepresentation
renderFieldsCompoundShapeRepresentation :: Span.RenderedStrings -> WipFieldsCompoundShapeRepresentation -> Parts.FieldsCompoundShapeRepresentation
renderFieldsCompoundShapeRepresentation _ value = value

type WipFieldsConcatExpression = Parts.FieldsConcatExpression
renderFieldsConcatExpression :: Span.RenderedStrings -> WipFieldsConcatExpression -> Parts.FieldsConcatExpression
renderFieldsConcatExpression _ value = value

type WipFieldsConcentricityTolerance = Parts.FieldsConcentricityTolerance
renderFieldsConcentricityTolerance :: Span.RenderedStrings -> WipFieldsConcentricityTolerance -> Parts.FieldsConcentricityTolerance
renderFieldsConcentricityTolerance _ value = value

data WipFieldsConceptFeatureOperator
  = WipFieldsConceptFeatureOperator
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsConceptFeatureOperator :: Span.RenderedStrings -> WipFieldsConceptFeatureOperator -> Parts.FieldsConceptFeatureOperator
renderFieldsConceptFeatureOperator strings (WipFieldsConceptFeatureOperator field_name field_description) =
  Parts.FieldsConceptFeatureOperator (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsConceptFeatureRelationship
  = WipFieldsConceptFeatureRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      , relatedProductConceptFeature :: !(M.Ref (Domain.ProductConceptFeature))
      }

renderFieldsConceptFeatureRelationship :: Span.RenderedStrings -> WipFieldsConceptFeatureRelationship -> Parts.FieldsConceptFeatureRelationship
renderFieldsConceptFeatureRelationship strings (WipFieldsConceptFeatureRelationship field_name field_description field_relatingProductConceptFeature field_relatedProductConceptFeature) =
  Parts.FieldsConceptFeatureRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductConceptFeature) (field_relatedProductConceptFeature)

type WipFieldsConceptFeatureRelationshipWithCondition = Parts.FieldsConceptFeatureRelationshipWithCondition
renderFieldsConceptFeatureRelationshipWithCondition :: Span.RenderedStrings -> WipFieldsConceptFeatureRelationshipWithCondition -> Parts.FieldsConceptFeatureRelationshipWithCondition
renderFieldsConceptFeatureRelationshipWithCondition _ value = value

type WipFieldsConditionalConceptFeature = Parts.FieldsConditionalConceptFeature
renderFieldsConditionalConceptFeature :: Span.RenderedStrings -> WipFieldsConditionalConceptFeature -> Parts.FieldsConditionalConceptFeature
renderFieldsConditionalConceptFeature _ value = value

type WipFieldsConfigurableItem = Parts.FieldsConfigurableItem
renderFieldsConfigurableItem :: Span.RenderedStrings -> WipFieldsConfigurableItem -> Parts.FieldsConfigurableItem
renderFieldsConfigurableItem _ value = value

type WipFieldsConfigurationDefinition = Parts.FieldsConfigurationDefinition
renderFieldsConfigurationDefinition :: Span.RenderedStrings -> WipFieldsConfigurationDefinition -> Parts.FieldsConfigurationDefinition
renderFieldsConfigurationDefinition _ value = value

type WipFieldsConfigurationDesign = Parts.FieldsConfigurationDesign
renderFieldsConfigurationDesign :: Span.RenderedStrings -> WipFieldsConfigurationDesign -> Parts.FieldsConfigurationDesign
renderFieldsConfigurationDesign _ value = value

type WipFieldsConfigurationEffectivity = Parts.FieldsConfigurationEffectivity
renderFieldsConfigurationEffectivity :: Span.RenderedStrings -> WipFieldsConfigurationEffectivity -> Parts.FieldsConfigurationEffectivity
renderFieldsConfigurationEffectivity _ value = value

type WipFieldsConfigurationInterpolation = Parts.FieldsConfigurationInterpolation
renderFieldsConfigurationInterpolation :: Span.RenderedStrings -> WipFieldsConfigurationInterpolation -> Parts.FieldsConfigurationInterpolation
renderFieldsConfigurationInterpolation _ value = value

data WipFieldsConfigurationItem
  = WipFieldsConfigurationItem
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , itemConcept :: !(M.Ref (Domain.ProductConcept))
      , purpose :: !(P.Maybe (WipLabel))
      }

renderFieldsConfigurationItem :: Span.RenderedStrings -> WipFieldsConfigurationItem -> Parts.FieldsConfigurationItem
renderFieldsConfigurationItem strings (WipFieldsConfigurationItem field_id field_name field_description field_itemConcept field_purpose) =
  Parts.FieldsConfigurationItem (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_itemConcept) (case field_purpose of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

type WipFieldsConfiguredEffectivityAssignment = Parts.FieldsConfiguredEffectivityAssignment
renderFieldsConfiguredEffectivityAssignment :: Span.RenderedStrings -> WipFieldsConfiguredEffectivityAssignment -> Parts.FieldsConfiguredEffectivityAssignment
renderFieldsConfiguredEffectivityAssignment _ value = value

type WipFieldsConfiguredEffectivityContextAssignment = Parts.FieldsConfiguredEffectivityContextAssignment
renderFieldsConfiguredEffectivityContextAssignment :: Span.RenderedStrings -> WipFieldsConfiguredEffectivityContextAssignment -> Parts.FieldsConfiguredEffectivityContextAssignment
renderFieldsConfiguredEffectivityContextAssignment _ value = value

type WipFieldsConic = Parts.FieldsConic
renderFieldsConic :: Span.RenderedStrings -> WipFieldsConic -> Parts.FieldsConic
renderFieldsConic _ value = value

type WipFieldsConicalSurface = Parts.FieldsConicalSurface
renderFieldsConicalSurface :: Span.RenderedStrings -> WipFieldsConicalSurface -> Parts.FieldsConicalSurface
renderFieldsConicalSurface _ value = value

type WipFieldsConnectedEdgeSet = Parts.FieldsConnectedEdgeSet
renderFieldsConnectedEdgeSet :: Span.RenderedStrings -> WipFieldsConnectedEdgeSet -> Parts.FieldsConnectedEdgeSet
renderFieldsConnectedEdgeSet _ value = value

type WipFieldsConnectedFaceSet = Parts.FieldsConnectedFaceSet
renderFieldsConnectedFaceSet :: Span.RenderedStrings -> WipFieldsConnectedFaceSet -> Parts.FieldsConnectedFaceSet
renderFieldsConnectedFaceSet _ value = value

type WipFieldsConnectedFaceSubSet = Parts.FieldsConnectedFaceSubSet
renderFieldsConnectedFaceSubSet :: Span.RenderedStrings -> WipFieldsConnectedFaceSubSet -> Parts.FieldsConnectedFaceSubSet
renderFieldsConnectedFaceSubSet _ value = value

type WipFieldsConstructiveGeometryRepresentation = Parts.FieldsConstructiveGeometryRepresentation
renderFieldsConstructiveGeometryRepresentation :: Span.RenderedStrings -> WipFieldsConstructiveGeometryRepresentation -> Parts.FieldsConstructiveGeometryRepresentation
renderFieldsConstructiveGeometryRepresentation _ value = value

type WipFieldsConstructiveGeometryRepresentationRelationship = Parts.FieldsConstructiveGeometryRepresentationRelationship
renderFieldsConstructiveGeometryRepresentationRelationship :: Span.RenderedStrings -> WipFieldsConstructiveGeometryRepresentationRelationship -> Parts.FieldsConstructiveGeometryRepresentationRelationship
renderFieldsConstructiveGeometryRepresentationRelationship _ value = value

type WipFieldsContactRatioRepresentation = Parts.FieldsContactRatioRepresentation
renderFieldsContactRatioRepresentation :: Span.RenderedStrings -> WipFieldsContactRatioRepresentation -> Parts.FieldsContactRatioRepresentation
renderFieldsContactRatioRepresentation _ value = value

type WipFieldsContextDependentInvisibility = Parts.FieldsContextDependentInvisibility
renderFieldsContextDependentInvisibility :: Span.RenderedStrings -> WipFieldsContextDependentInvisibility -> Parts.FieldsContextDependentInvisibility
renderFieldsContextDependentInvisibility _ value = value

type WipFieldsContextDependentOverRidingStyledItem = Parts.FieldsContextDependentOverRidingStyledItem
renderFieldsContextDependentOverRidingStyledItem :: Span.RenderedStrings -> WipFieldsContextDependentOverRidingStyledItem -> Parts.FieldsContextDependentOverRidingStyledItem
renderFieldsContextDependentOverRidingStyledItem _ value = value

type WipFieldsContextDependentShapeRepresentation = Parts.FieldsContextDependentShapeRepresentation
renderFieldsContextDependentShapeRepresentation :: Span.RenderedStrings -> WipFieldsContextDependentShapeRepresentation -> Parts.FieldsContextDependentShapeRepresentation
renderFieldsContextDependentShapeRepresentation _ value = value

data WipFieldsContextDependentUnit
  = WipFieldsContextDependentUnit
      { name :: !(WipLabel)
      }

renderFieldsContextDependentUnit :: Span.RenderedStrings -> WipFieldsContextDependentUnit -> Parts.FieldsContextDependentUnit
renderFieldsContextDependentUnit strings (WipFieldsContextDependentUnit field_name) =
  Parts.FieldsContextDependentUnit (renderLabel strings field_name)

data WipFieldsContract
  = WipFieldsContract
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , kind :: !(M.Ref (Domain.ContractType))
      }

renderFieldsContract :: Span.RenderedStrings -> WipFieldsContract -> Parts.FieldsContract
renderFieldsContract strings (WipFieldsContract field_name field_purpose field_kind) =
  Parts.FieldsContract (renderLabel strings field_name) (renderText strings field_purpose) (field_kind)

type WipFieldsContractAssignment = Parts.FieldsContractAssignment
renderFieldsContractAssignment :: Span.RenderedStrings -> WipFieldsContractAssignment -> Parts.FieldsContractAssignment
renderFieldsContractAssignment _ value = value

data WipFieldsContractType
  = WipFieldsContractType
      { description :: !(WipLabel)
      }

renderFieldsContractType :: Span.RenderedStrings -> WipFieldsContractType -> Parts.FieldsContractType
renderFieldsContractType strings (WipFieldsContractType field_description) =
  Parts.FieldsContractType (renderLabel strings field_description)

data WipFieldsConversionBasedUnit
  = WipFieldsConversionBasedUnit
      { name :: !(WipLabel)
      , conversionFactor :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderFieldsConversionBasedUnit :: Span.RenderedStrings -> WipFieldsConversionBasedUnit -> Parts.FieldsConversionBasedUnit
renderFieldsConversionBasedUnit strings (WipFieldsConversionBasedUnit field_name field_conversionFactor) =
  Parts.FieldsConversionBasedUnit (renderLabel strings field_name) (field_conversionFactor)

type WipFieldsCoordinatedUniversalTimeOffset = Parts.FieldsCoordinatedUniversalTimeOffset
renderFieldsCoordinatedUniversalTimeOffset :: Span.RenderedStrings -> WipFieldsCoordinatedUniversalTimeOffset -> Parts.FieldsCoordinatedUniversalTimeOffset
renderFieldsCoordinatedUniversalTimeOffset _ value = value

type WipFieldsCosFunction = Parts.FieldsCosFunction
renderFieldsCosFunction :: Span.RenderedStrings -> WipFieldsCosFunction -> Parts.FieldsCosFunction
renderFieldsCosFunction _ value = value

type WipFieldsCsgShapeRepresentation = Parts.FieldsCsgShapeRepresentation
renderFieldsCsgShapeRepresentation :: Span.RenderedStrings -> WipFieldsCsgShapeRepresentation -> Parts.FieldsCsgShapeRepresentation
renderFieldsCsgShapeRepresentation _ value = value

type WipFieldsCsgSolid = Parts.FieldsCsgSolid
renderFieldsCsgSolid :: Span.RenderedStrings -> WipFieldsCsgSolid -> Parts.FieldsCsgSolid
renderFieldsCsgSolid _ value = value

type WipFieldsCurve = Parts.FieldsCurve
renderFieldsCurve :: Span.RenderedStrings -> WipFieldsCurve -> Parts.FieldsCurve
renderFieldsCurve _ value = value

type WipFieldsCurveBoundedSurface = Parts.FieldsCurveBoundedSurface
renderFieldsCurveBoundedSurface :: Span.RenderedStrings -> WipFieldsCurveBoundedSurface -> Parts.FieldsCurveBoundedSurface
renderFieldsCurveBoundedSurface _ value = value

type WipFieldsCurveDimension = Parts.FieldsCurveDimension
renderFieldsCurveDimension :: Span.RenderedStrings -> WipFieldsCurveDimension -> Parts.FieldsCurveDimension
renderFieldsCurveDimension _ value = value

type WipFieldsCurveReplica = Parts.FieldsCurveReplica
renderFieldsCurveReplica :: Span.RenderedStrings -> WipFieldsCurveReplica -> Parts.FieldsCurveReplica
renderFieldsCurveReplica _ value = value

data WipFieldsCurveStyle
  = WipFieldsCurveStyle
      { name :: !(WipLabel)
      , curveFont :: !(Domain.CurveFontOrScaledCurveFontSelect)
      , curveWidth :: !(WipSizeSelect)
      , curveColour :: !(M.Ref (Domain.Colour))
      }

renderFieldsCurveStyle :: Span.RenderedStrings -> WipFieldsCurveStyle -> Parts.FieldsCurveStyle
renderFieldsCurveStyle strings (WipFieldsCurveStyle field_name field_curveFont field_curveWidth field_curveColour) =
  Parts.FieldsCurveStyle (renderLabel strings field_name) (field_curveFont) (renderSizeSelect strings field_curveWidth) (field_curveColour)

data WipFieldsCurveStyleFont
  = WipFieldsCurveStyleFont
      { name :: !(WipLabel)
      , patternList :: !(A.PrimArray (M.Ref (Domain.CurveStyleFontPattern)))
      }

renderFieldsCurveStyleFont :: Span.RenderedStrings -> WipFieldsCurveStyleFont -> Parts.FieldsCurveStyleFont
renderFieldsCurveStyleFont strings (WipFieldsCurveStyleFont field_name field_patternList) =
  Parts.FieldsCurveStyleFont (renderLabel strings field_name) (field_patternList)

type WipFieldsCurveStyleFontPattern = Parts.FieldsCurveStyleFontPattern
renderFieldsCurveStyleFontPattern :: Span.RenderedStrings -> WipFieldsCurveStyleFontPattern -> Parts.FieldsCurveStyleFontPattern
renderFieldsCurveStyleFontPattern _ value = value

type WipFieldsCurveStyleRendering = Parts.FieldsCurveStyleRendering
renderFieldsCurveStyleRendering :: Span.RenderedStrings -> WipFieldsCurveStyleRendering -> Parts.FieldsCurveStyleRendering
renderFieldsCurveStyleRendering _ value = value

type WipFieldsCurveSweptSolidShapeRepresentation = Parts.FieldsCurveSweptSolidShapeRepresentation
renderFieldsCurveSweptSolidShapeRepresentation :: Span.RenderedStrings -> WipFieldsCurveSweptSolidShapeRepresentation -> Parts.FieldsCurveSweptSolidShapeRepresentation
renderFieldsCurveSweptSolidShapeRepresentation _ value = value

type WipFieldsCylindricalPair = Parts.FieldsCylindricalPair
renderFieldsCylindricalPair :: Span.RenderedStrings -> WipFieldsCylindricalPair -> Parts.FieldsCylindricalPair
renderFieldsCylindricalPair _ value = value

type WipFieldsCylindricalPairRange = Parts.FieldsCylindricalPairRange
renderFieldsCylindricalPairRange :: Span.RenderedStrings -> WipFieldsCylindricalPairRange -> Parts.FieldsCylindricalPairRange
renderFieldsCylindricalPairRange _ value = value

type WipFieldsCylindricalPairValue = Parts.FieldsCylindricalPairValue
renderFieldsCylindricalPairValue :: Span.RenderedStrings -> WipFieldsCylindricalPairValue -> Parts.FieldsCylindricalPairValue
renderFieldsCylindricalPairValue _ value = value

type WipFieldsCylindricalSurface = Parts.FieldsCylindricalSurface
renderFieldsCylindricalSurface :: Span.RenderedStrings -> WipFieldsCylindricalSurface -> Parts.FieldsCylindricalSurface
renderFieldsCylindricalSurface _ value = value

type WipFieldsCylindricityTolerance = Parts.FieldsCylindricityTolerance
renderFieldsCylindricityTolerance :: Span.RenderedStrings -> WipFieldsCylindricityTolerance -> Parts.FieldsCylindricityTolerance
renderFieldsCylindricityTolerance _ value = value

data WipFieldsDataEnvironment
  = WipFieldsDataEnvironment
      { name :: !(WipLabel)
      , description :: !(WipText)
      , elements :: !(A.PrimArray (M.Ref (Domain.PropertyDefinitionRepresentation)))
      }

renderFieldsDataEnvironment :: Span.RenderedStrings -> WipFieldsDataEnvironment -> Parts.FieldsDataEnvironment
renderFieldsDataEnvironment strings (WipFieldsDataEnvironment field_name field_description field_elements) =
  Parts.FieldsDataEnvironment (renderLabel strings field_name) (renderText strings field_description) (field_elements)

type WipFieldsDate = Parts.FieldsDate
renderFieldsDate :: Span.RenderedStrings -> WipFieldsDate -> Parts.FieldsDate
renderFieldsDate _ value = value

type WipFieldsDateAndTime = Parts.FieldsDateAndTime
renderFieldsDateAndTime :: Span.RenderedStrings -> WipFieldsDateAndTime -> Parts.FieldsDateAndTime
renderFieldsDateAndTime _ value = value

type WipFieldsDateAndTimeAssignment = Parts.FieldsDateAndTimeAssignment
renderFieldsDateAndTimeAssignment :: Span.RenderedStrings -> WipFieldsDateAndTimeAssignment -> Parts.FieldsDateAndTimeAssignment
renderFieldsDateAndTimeAssignment _ value = value

type WipFieldsDateAssignment = Parts.FieldsDateAssignment
renderFieldsDateAssignment :: Span.RenderedStrings -> WipFieldsDateAssignment -> Parts.FieldsDateAssignment
renderFieldsDateAssignment _ value = value

data WipFieldsDateRole
  = WipFieldsDateRole
      { name :: !(WipLabel)
      }

renderFieldsDateRole :: Span.RenderedStrings -> WipFieldsDateRole -> Parts.FieldsDateRole
renderFieldsDateRole strings (WipFieldsDateRole field_name) =
  Parts.FieldsDateRole (renderLabel strings field_name)

data WipFieldsDateTimeRole
  = WipFieldsDateTimeRole
      { name :: !(WipLabel)
      }

renderFieldsDateTimeRole :: Span.RenderedStrings -> WipFieldsDateTimeRole -> Parts.FieldsDateTimeRole
renderFieldsDateTimeRole strings (WipFieldsDateTimeRole field_name) =
  Parts.FieldsDateTimeRole (renderLabel strings field_name)

type WipFieldsDatedEffectivity = Parts.FieldsDatedEffectivity
renderFieldsDatedEffectivity :: Span.RenderedStrings -> WipFieldsDatedEffectivity -> Parts.FieldsDatedEffectivity
renderFieldsDatedEffectivity _ value = value

data WipFieldsDatum
  = WipFieldsDatum
      { identification :: !(WipIdentifier)
      }

renderFieldsDatum :: Span.RenderedStrings -> WipFieldsDatum -> Parts.FieldsDatum
renderFieldsDatum strings (WipFieldsDatum field_identification) =
  Parts.FieldsDatum (renderIdentifier strings field_identification)

type WipFieldsDatumFeature = Parts.FieldsDatumFeature
renderFieldsDatumFeature :: Span.RenderedStrings -> WipFieldsDatumFeature -> Parts.FieldsDatumFeature
renderFieldsDatumFeature _ value = value

type WipFieldsDatumFeatureCallout = Parts.FieldsDatumFeatureCallout
renderFieldsDatumFeatureCallout :: Span.RenderedStrings -> WipFieldsDatumFeatureCallout -> Parts.FieldsDatumFeatureCallout
renderFieldsDatumFeatureCallout _ value = value

type WipFieldsDatumReference = Parts.FieldsDatumReference
renderFieldsDatumReference :: Span.RenderedStrings -> WipFieldsDatumReference -> Parts.FieldsDatumReference
renderFieldsDatumReference _ value = value

data WipFieldsDatumTarget
  = WipFieldsDatumTarget
      { targetId :: !(WipIdentifier)
      }

renderFieldsDatumTarget :: Span.RenderedStrings -> WipFieldsDatumTarget -> Parts.FieldsDatumTarget
renderFieldsDatumTarget strings (WipFieldsDatumTarget field_targetId) =
  Parts.FieldsDatumTarget (renderIdentifier strings field_targetId)

type WipFieldsDatumTargetCallout = Parts.FieldsDatumTargetCallout
renderFieldsDatumTargetCallout :: Span.RenderedStrings -> WipFieldsDatumTargetCallout -> Parts.FieldsDatumTargetCallout
renderFieldsDatumTargetCallout _ value = value

type WipFieldsDefaultToleranceTable = Parts.FieldsDefaultToleranceTable
renderFieldsDefaultToleranceTable :: Span.RenderedStrings -> WipFieldsDefaultToleranceTable -> Parts.FieldsDefaultToleranceTable
renderFieldsDefaultToleranceTable _ value = value

type WipFieldsDefaultToleranceTableCell = Parts.FieldsDefaultToleranceTableCell
renderFieldsDefaultToleranceTableCell :: Span.RenderedStrings -> WipFieldsDefaultToleranceTableCell -> Parts.FieldsDefaultToleranceTableCell
renderFieldsDefaultToleranceTableCell _ value = value

type WipFieldsDefinedCharacterGlyph = Parts.FieldsDefinedCharacterGlyph
renderFieldsDefinedCharacterGlyph :: Span.RenderedStrings -> WipFieldsDefinedCharacterGlyph -> Parts.FieldsDefinedCharacterGlyph
renderFieldsDefinedCharacterGlyph _ value = value

type WipFieldsDefinedFunction = Parts.FieldsDefinedFunction
renderFieldsDefinedFunction :: Span.RenderedStrings -> WipFieldsDefinedFunction -> Parts.FieldsDefinedFunction
renderFieldsDefinedFunction _ value = value

type WipFieldsDefinedSymbol = Parts.FieldsDefinedSymbol
renderFieldsDefinedSymbol :: Span.RenderedStrings -> WipFieldsDefinedSymbol -> Parts.FieldsDefinedSymbol
renderFieldsDefinedSymbol _ value = value

type WipFieldsDefinitionalRepresentation = Parts.FieldsDefinitionalRepresentation
renderFieldsDefinitionalRepresentation :: Span.RenderedStrings -> WipFieldsDefinitionalRepresentation -> Parts.FieldsDefinitionalRepresentation
renderFieldsDefinitionalRepresentation _ value = value

type WipFieldsDegeneratePcurve = Parts.FieldsDegeneratePcurve
renderFieldsDegeneratePcurve :: Span.RenderedStrings -> WipFieldsDegeneratePcurve -> Parts.FieldsDegeneratePcurve
renderFieldsDegeneratePcurve _ value = value

type WipFieldsDegenerateToroidalSurface = Parts.FieldsDegenerateToroidalSurface
renderFieldsDegenerateToroidalSurface :: Span.RenderedStrings -> WipFieldsDegenerateToroidalSurface -> Parts.FieldsDegenerateToroidalSurface
renderFieldsDegenerateToroidalSurface _ value = value

type WipFieldsDerivedShapeAspect = Parts.FieldsDerivedShapeAspect
renderFieldsDerivedShapeAspect :: Span.RenderedStrings -> WipFieldsDerivedShapeAspect -> Parts.FieldsDerivedShapeAspect
renderFieldsDerivedShapeAspect _ value = value

type WipFieldsDerivedUnit = Parts.FieldsDerivedUnit
renderFieldsDerivedUnit :: Span.RenderedStrings -> WipFieldsDerivedUnit -> Parts.FieldsDerivedUnit
renderFieldsDerivedUnit _ value = value

type WipFieldsDerivedUnitElement = Parts.FieldsDerivedUnitElement
renderFieldsDerivedUnitElement :: Span.RenderedStrings -> WipFieldsDerivedUnitElement -> Parts.FieldsDerivedUnitElement
renderFieldsDerivedUnitElement _ value = value

type WipFieldsDerivedUnitVariable = Parts.FieldsDerivedUnitVariable
renderFieldsDerivedUnitVariable :: Span.RenderedStrings -> WipFieldsDerivedUnitVariable -> Parts.FieldsDerivedUnitVariable
renderFieldsDerivedUnitVariable _ value = value

data WipFieldsDescriptionAttribute
  = WipFieldsDescriptionAttribute
      { attributeValue :: !(WipText)
      , describedItem :: !(Domain.DescriptionAttributeSelect)
      }

renderFieldsDescriptionAttribute :: Span.RenderedStrings -> WipFieldsDescriptionAttribute -> Parts.FieldsDescriptionAttribute
renderFieldsDescriptionAttribute strings (WipFieldsDescriptionAttribute field_attributeValue field_describedItem) =
  Parts.FieldsDescriptionAttribute (renderText strings field_attributeValue) (field_describedItem)

data WipFieldsDescriptiveRepresentationItem
  = WipFieldsDescriptiveRepresentationItem
      { description :: !(WipText)
      }

renderFieldsDescriptiveRepresentationItem :: Span.RenderedStrings -> WipFieldsDescriptiveRepresentationItem -> Parts.FieldsDescriptiveRepresentationItem
renderFieldsDescriptiveRepresentationItem strings (WipFieldsDescriptiveRepresentationItem field_description) =
  Parts.FieldsDescriptiveRepresentationItem (renderText strings field_description)

type WipFieldsDiameterDimension = Parts.FieldsDiameterDimension
renderFieldsDiameterDimension :: Span.RenderedStrings -> WipFieldsDiameterDimension -> Parts.FieldsDiameterDimension
renderFieldsDiameterDimension _ value = value

type WipFieldsDimensionCallout = Parts.FieldsDimensionCallout
renderFieldsDimensionCallout :: Span.RenderedStrings -> WipFieldsDimensionCallout -> Parts.FieldsDimensionCallout
renderFieldsDimensionCallout _ value = value

type WipFieldsDimensionCalloutComponentRelationship = Parts.FieldsDimensionCalloutComponentRelationship
renderFieldsDimensionCalloutComponentRelationship :: Span.RenderedStrings -> WipFieldsDimensionCalloutComponentRelationship -> Parts.FieldsDimensionCalloutComponentRelationship
renderFieldsDimensionCalloutComponentRelationship _ value = value

type WipFieldsDimensionCalloutRelationship = Parts.FieldsDimensionCalloutRelationship
renderFieldsDimensionCalloutRelationship :: Span.RenderedStrings -> WipFieldsDimensionCalloutRelationship -> Parts.FieldsDimensionCalloutRelationship
renderFieldsDimensionCalloutRelationship _ value = value

type WipFieldsDimensionCurve = Parts.FieldsDimensionCurve
renderFieldsDimensionCurve :: Span.RenderedStrings -> WipFieldsDimensionCurve -> Parts.FieldsDimensionCurve
renderFieldsDimensionCurve _ value = value

type WipFieldsDimensionCurveDirectedCallout = Parts.FieldsDimensionCurveDirectedCallout
renderFieldsDimensionCurveDirectedCallout :: Span.RenderedStrings -> WipFieldsDimensionCurveDirectedCallout -> Parts.FieldsDimensionCurveDirectedCallout
renderFieldsDimensionCurveDirectedCallout _ value = value

type WipFieldsDimensionCurveTerminator = Parts.FieldsDimensionCurveTerminator
renderFieldsDimensionCurveTerminator :: Span.RenderedStrings -> WipFieldsDimensionCurveTerminator -> Parts.FieldsDimensionCurveTerminator
renderFieldsDimensionCurveTerminator _ value = value

type WipFieldsDimensionPair = Parts.FieldsDimensionPair
renderFieldsDimensionPair :: Span.RenderedStrings -> WipFieldsDimensionPair -> Parts.FieldsDimensionPair
renderFieldsDimensionPair _ value = value

type WipFieldsDimensionRelatedToleranceZoneElement = Parts.FieldsDimensionRelatedToleranceZoneElement
renderFieldsDimensionRelatedToleranceZoneElement :: Span.RenderedStrings -> WipFieldsDimensionRelatedToleranceZoneElement -> Parts.FieldsDimensionRelatedToleranceZoneElement
renderFieldsDimensionRelatedToleranceZoneElement _ value = value

type WipFieldsDimensionTextAssociativity = Parts.FieldsDimensionTextAssociativity
renderFieldsDimensionTextAssociativity :: Span.RenderedStrings -> WipFieldsDimensionTextAssociativity -> Parts.FieldsDimensionTextAssociativity
renderFieldsDimensionTextAssociativity _ value = value

type WipFieldsDimensionalCharacteristicRepresentation = Parts.FieldsDimensionalCharacteristicRepresentation
renderFieldsDimensionalCharacteristicRepresentation :: Span.RenderedStrings -> WipFieldsDimensionalCharacteristicRepresentation -> Parts.FieldsDimensionalCharacteristicRepresentation
renderFieldsDimensionalCharacteristicRepresentation _ value = value

type WipFieldsDimensionalExponents = Parts.FieldsDimensionalExponents
renderFieldsDimensionalExponents :: Span.RenderedStrings -> WipFieldsDimensionalExponents -> Parts.FieldsDimensionalExponents
renderFieldsDimensionalExponents _ value = value

type WipFieldsDimensionalLocation = Parts.FieldsDimensionalLocation
renderFieldsDimensionalLocation :: Span.RenderedStrings -> WipFieldsDimensionalLocation -> Parts.FieldsDimensionalLocation
renderFieldsDimensionalLocation _ value = value

type WipFieldsDimensionalLocationWithPath = Parts.FieldsDimensionalLocationWithPath
renderFieldsDimensionalLocationWithPath :: Span.RenderedStrings -> WipFieldsDimensionalLocationWithPath -> Parts.FieldsDimensionalLocationWithPath
renderFieldsDimensionalLocationWithPath _ value = value

data WipFieldsDimensionalSize
  = WipFieldsDimensionalSize
      { appliesTo :: !(M.Ref (Domain.ShapeAspect))
      , name :: !(WipLabel)
      }

renderFieldsDimensionalSize :: Span.RenderedStrings -> WipFieldsDimensionalSize -> Parts.FieldsDimensionalSize
renderFieldsDimensionalSize strings (WipFieldsDimensionalSize field_appliesTo field_name) =
  Parts.FieldsDimensionalSize (field_appliesTo) (renderLabel strings field_name)

type WipFieldsDimensionalSizeWithPath = Parts.FieldsDimensionalSizeWithPath
renderFieldsDimensionalSizeWithPath :: Span.RenderedStrings -> WipFieldsDimensionalSizeWithPath -> Parts.FieldsDimensionalSizeWithPath
renderFieldsDimensionalSizeWithPath _ value = value

type WipFieldsDirectedAction = Parts.FieldsDirectedAction
renderFieldsDirectedAction :: Span.RenderedStrings -> WipFieldsDirectedAction -> Parts.FieldsDirectedAction
renderFieldsDirectedAction _ value = value

type WipFieldsDirectedAngle = Parts.FieldsDirectedAngle
renderFieldsDirectedAngle :: Span.RenderedStrings -> WipFieldsDirectedAngle -> Parts.FieldsDirectedAngle
renderFieldsDirectedAngle _ value = value

type WipFieldsDirectedDimensionalLocation = Parts.FieldsDirectedDimensionalLocation
renderFieldsDirectedDimensionalLocation :: Span.RenderedStrings -> WipFieldsDirectedDimensionalLocation -> Parts.FieldsDirectedDimensionalLocation
renderFieldsDirectedDimensionalLocation _ value = value

type WipFieldsDirection = Parts.FieldsDirection
renderFieldsDirection :: Span.RenderedStrings -> WipFieldsDirection -> Parts.FieldsDirection
renderFieldsDirection _ value = value

type WipFieldsDirectionShapeRepresentation = Parts.FieldsDirectionShapeRepresentation
renderFieldsDirectionShapeRepresentation :: Span.RenderedStrings -> WipFieldsDirectionShapeRepresentation -> Parts.FieldsDirectionShapeRepresentation
renderFieldsDirectionShapeRepresentation _ value = value

type WipFieldsDivExpression = Parts.FieldsDivExpression
renderFieldsDivExpression :: Span.RenderedStrings -> WipFieldsDivExpression -> Parts.FieldsDivExpression
renderFieldsDivExpression _ value = value

data WipFieldsDocument
  = WipFieldsDocument
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , kind :: !(M.Ref (Domain.DocumentType))
      }

renderFieldsDocument :: Span.RenderedStrings -> WipFieldsDocument -> Parts.FieldsDocument
renderFieldsDocument strings (WipFieldsDocument field_id field_name field_description field_kind) =
  Parts.FieldsDocument (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_kind)

type WipFieldsDocumentFile = Parts.FieldsDocumentFile
renderFieldsDocumentFile :: Span.RenderedStrings -> WipFieldsDocumentFile -> Parts.FieldsDocumentFile
renderFieldsDocumentFile _ value = value

data WipFieldsDocumentProductAssociation
  = WipFieldsDocumentProductAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingDocument :: !(M.Ref (Domain.Document))
      , relatedProduct :: !(Domain.ProductOrFormationOrDefinition)
      }

renderFieldsDocumentProductAssociation :: Span.RenderedStrings -> WipFieldsDocumentProductAssociation -> Parts.FieldsDocumentProductAssociation
renderFieldsDocumentProductAssociation strings (WipFieldsDocumentProductAssociation field_name field_description field_relatingDocument field_relatedProduct) =
  Parts.FieldsDocumentProductAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingDocument) (field_relatedProduct)

type WipFieldsDocumentProductEquivalence = Parts.FieldsDocumentProductEquivalence
renderFieldsDocumentProductEquivalence :: Span.RenderedStrings -> WipFieldsDocumentProductEquivalence -> Parts.FieldsDocumentProductEquivalence
renderFieldsDocumentProductEquivalence _ value = value

data WipFieldsDocumentReference
  = WipFieldsDocumentReference
      { assignedDocument :: !(M.Ref (Domain.Document))
      , source :: !(WipLabel)
      }

renderFieldsDocumentReference :: Span.RenderedStrings -> WipFieldsDocumentReference -> Parts.FieldsDocumentReference
renderFieldsDocumentReference strings (WipFieldsDocumentReference field_assignedDocument field_source) =
  Parts.FieldsDocumentReference (field_assignedDocument) (renderLabel strings field_source)

data WipFieldsDocumentRelationship
  = WipFieldsDocumentRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingDocument :: !(M.Ref (Domain.Document))
      , relatedDocument :: !(M.Ref (Domain.Document))
      }

renderFieldsDocumentRelationship :: Span.RenderedStrings -> WipFieldsDocumentRelationship -> Parts.FieldsDocumentRelationship
renderFieldsDocumentRelationship strings (WipFieldsDocumentRelationship field_name field_description field_relatingDocument field_relatedDocument) =
  Parts.FieldsDocumentRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingDocument) (field_relatedDocument)

data WipFieldsDocumentRepresentationType
  = WipFieldsDocumentRepresentationType
      { name :: !(WipLabel)
      , representedDocument :: !(M.Ref (Domain.Document))
      }

renderFieldsDocumentRepresentationType :: Span.RenderedStrings -> WipFieldsDocumentRepresentationType -> Parts.FieldsDocumentRepresentationType
renderFieldsDocumentRepresentationType strings (WipFieldsDocumentRepresentationType field_name field_representedDocument) =
  Parts.FieldsDocumentRepresentationType (renderLabel strings field_name) (field_representedDocument)

data WipFieldsDocumentType
  = WipFieldsDocumentType
      { productDataType :: !(WipLabel)
      }

renderFieldsDocumentType :: Span.RenderedStrings -> WipFieldsDocumentType -> Parts.FieldsDocumentType
renderFieldsDocumentType strings (WipFieldsDocumentType field_productDataType) =
  Parts.FieldsDocumentType (renderLabel strings field_productDataType)

data WipFieldsDocumentUsageConstraint
  = WipFieldsDocumentUsageConstraint
      { source :: !(M.Ref (Domain.Document))
      , subjectElement :: !(WipLabel)
      , subjectElementValue :: !(WipText)
      }

renderFieldsDocumentUsageConstraint :: Span.RenderedStrings -> WipFieldsDocumentUsageConstraint -> Parts.FieldsDocumentUsageConstraint
renderFieldsDocumentUsageConstraint strings (WipFieldsDocumentUsageConstraint field_source field_subjectElement field_subjectElementValue) =
  Parts.FieldsDocumentUsageConstraint (field_source) (renderLabel strings field_subjectElement) (renderText strings field_subjectElementValue)

type WipFieldsDocumentUsageConstraintAssignment = Parts.FieldsDocumentUsageConstraintAssignment
renderFieldsDocumentUsageConstraintAssignment :: Span.RenderedStrings -> WipFieldsDocumentUsageConstraintAssignment -> Parts.FieldsDocumentUsageConstraintAssignment
renderFieldsDocumentUsageConstraintAssignment _ value = value

data WipFieldsDocumentUsageRole
  = WipFieldsDocumentUsageRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsDocumentUsageRole :: Span.RenderedStrings -> WipFieldsDocumentUsageRole -> Parts.FieldsDocumentUsageRole
renderFieldsDocumentUsageRole strings (WipFieldsDocumentUsageRole field_name field_description) =
  Parts.FieldsDocumentUsageRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsDraughtingAnnotationOccurrence = Parts.FieldsDraughtingAnnotationOccurrence
renderFieldsDraughtingAnnotationOccurrence :: Span.RenderedStrings -> WipFieldsDraughtingAnnotationOccurrence -> Parts.FieldsDraughtingAnnotationOccurrence
renderFieldsDraughtingAnnotationOccurrence _ value = value

type WipFieldsDraughtingCallout = Parts.FieldsDraughtingCallout
renderFieldsDraughtingCallout :: Span.RenderedStrings -> WipFieldsDraughtingCallout -> Parts.FieldsDraughtingCallout
renderFieldsDraughtingCallout _ value = value

data WipFieldsDraughtingCalloutRelationship
  = WipFieldsDraughtingCalloutRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      , relatedDraughtingCallout :: !(M.Ref (Domain.DraughtingCallout))
      }

renderFieldsDraughtingCalloutRelationship :: Span.RenderedStrings -> WipFieldsDraughtingCalloutRelationship -> Parts.FieldsDraughtingCalloutRelationship
renderFieldsDraughtingCalloutRelationship strings (WipFieldsDraughtingCalloutRelationship field_name field_description field_relatingDraughtingCallout field_relatedDraughtingCallout) =
  Parts.FieldsDraughtingCalloutRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingDraughtingCallout) (field_relatedDraughtingCallout)

type WipFieldsDraughtingElements = Parts.FieldsDraughtingElements
renderFieldsDraughtingElements :: Span.RenderedStrings -> WipFieldsDraughtingElements -> Parts.FieldsDraughtingElements
renderFieldsDraughtingElements _ value = value

type WipFieldsDraughtingModel = Parts.FieldsDraughtingModel
renderFieldsDraughtingModel :: Span.RenderedStrings -> WipFieldsDraughtingModel -> Parts.FieldsDraughtingModel
renderFieldsDraughtingModel _ value = value

type WipFieldsDraughtingModelItemAssociation = Parts.FieldsDraughtingModelItemAssociation
renderFieldsDraughtingModelItemAssociation :: Span.RenderedStrings -> WipFieldsDraughtingModelItemAssociation -> Parts.FieldsDraughtingModelItemAssociation
renderFieldsDraughtingModelItemAssociation _ value = value

type WipFieldsDraughtingPreDefinedColour = Parts.FieldsDraughtingPreDefinedColour
renderFieldsDraughtingPreDefinedColour :: Span.RenderedStrings -> WipFieldsDraughtingPreDefinedColour -> Parts.FieldsDraughtingPreDefinedColour
renderFieldsDraughtingPreDefinedColour _ value = value

type WipFieldsDraughtingPreDefinedCurveFont = Parts.FieldsDraughtingPreDefinedCurveFont
renderFieldsDraughtingPreDefinedCurveFont :: Span.RenderedStrings -> WipFieldsDraughtingPreDefinedCurveFont -> Parts.FieldsDraughtingPreDefinedCurveFont
renderFieldsDraughtingPreDefinedCurveFont _ value = value

type WipFieldsDraughtingPreDefinedTextFont = Parts.FieldsDraughtingPreDefinedTextFont
renderFieldsDraughtingPreDefinedTextFont :: Span.RenderedStrings -> WipFieldsDraughtingPreDefinedTextFont -> Parts.FieldsDraughtingPreDefinedTextFont
renderFieldsDraughtingPreDefinedTextFont _ value = value

type WipFieldsDraughtingSpecificationReference = Parts.FieldsDraughtingSpecificationReference
renderFieldsDraughtingSpecificationReference :: Span.RenderedStrings -> WipFieldsDraughtingSpecificationReference -> Parts.FieldsDraughtingSpecificationReference
renderFieldsDraughtingSpecificationReference _ value = value

type WipFieldsDraughtingSubfigureRepresentation = Parts.FieldsDraughtingSubfigureRepresentation
renderFieldsDraughtingSubfigureRepresentation :: Span.RenderedStrings -> WipFieldsDraughtingSubfigureRepresentation -> Parts.FieldsDraughtingSubfigureRepresentation
renderFieldsDraughtingSubfigureRepresentation _ value = value

type WipFieldsDraughtingSymbolRepresentation = Parts.FieldsDraughtingSymbolRepresentation
renderFieldsDraughtingSymbolRepresentation :: Span.RenderedStrings -> WipFieldsDraughtingSymbolRepresentation -> Parts.FieldsDraughtingSymbolRepresentation
renderFieldsDraughtingSymbolRepresentation _ value = value

type WipFieldsDraughtingTextLiteralWithDelineation = Parts.FieldsDraughtingTextLiteralWithDelineation
renderFieldsDraughtingTextLiteralWithDelineation :: Span.RenderedStrings -> WipFieldsDraughtingTextLiteralWithDelineation -> Parts.FieldsDraughtingTextLiteralWithDelineation
renderFieldsDraughtingTextLiteralWithDelineation _ value = value

data WipFieldsDraughtingTitle
  = WipFieldsDraughtingTitle
      { items :: !(S.SmallArray (Domain.DraughtingTitledItem))
      , language :: !(WipLabel)
      , contents :: !(WipText)
      }

renderFieldsDraughtingTitle :: Span.RenderedStrings -> WipFieldsDraughtingTitle -> Parts.FieldsDraughtingTitle
renderFieldsDraughtingTitle strings (WipFieldsDraughtingTitle field_items field_language field_contents) =
  Parts.FieldsDraughtingTitle (field_items) (renderLabel strings field_language) (renderText strings field_contents)

data WipFieldsDrawingDefinition
  = WipFieldsDrawingDefinition
      { drawingNumber :: !(WipIdentifier)
      , drawingType :: !(P.Maybe (WipLabel))
      }

renderFieldsDrawingDefinition :: Span.RenderedStrings -> WipFieldsDrawingDefinition -> Parts.FieldsDrawingDefinition
renderFieldsDrawingDefinition strings (WipFieldsDrawingDefinition field_drawingNumber field_drawingType) =
  Parts.FieldsDrawingDefinition (renderIdentifier strings field_drawingNumber) (case field_drawingType of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) })

data WipFieldsDrawingRevision
  = WipFieldsDrawingRevision
      { revisionIdentifier :: !(WipIdentifier)
      , drawingIdentifier :: !(M.Ref (Domain.DrawingDefinition))
      , intendedScale :: !(P.Maybe (WipText))
      }

renderFieldsDrawingRevision :: Span.RenderedStrings -> WipFieldsDrawingRevision -> Parts.FieldsDrawingRevision
renderFieldsDrawingRevision strings (WipFieldsDrawingRevision field_revisionIdentifier field_drawingIdentifier field_intendedScale) =
  Parts.FieldsDrawingRevision (renderIdentifier strings field_revisionIdentifier) (field_drawingIdentifier) (case field_intendedScale of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsDrawingRevisionSequence = Parts.FieldsDrawingRevisionSequence
renderFieldsDrawingRevisionSequence :: Span.RenderedStrings -> WipFieldsDrawingRevisionSequence -> Parts.FieldsDrawingRevisionSequence
renderFieldsDrawingRevisionSequence _ value = value

type WipFieldsDrawingSheetLayout = Parts.FieldsDrawingSheetLayout
renderFieldsDrawingSheetLayout :: Span.RenderedStrings -> WipFieldsDrawingSheetLayout -> Parts.FieldsDrawingSheetLayout
renderFieldsDrawingSheetLayout _ value = value

data WipFieldsDrawingSheetRevision
  = WipFieldsDrawingSheetRevision
      { revisionIdentifier :: !(WipIdentifier)
      }

renderFieldsDrawingSheetRevision :: Span.RenderedStrings -> WipFieldsDrawingSheetRevision -> Parts.FieldsDrawingSheetRevision
renderFieldsDrawingSheetRevision strings (WipFieldsDrawingSheetRevision field_revisionIdentifier) =
  Parts.FieldsDrawingSheetRevision (renderIdentifier strings field_revisionIdentifier)

data WipFieldsDrawingSheetRevisionUsage
  = WipFieldsDrawingSheetRevisionUsage
      { sheetNumber :: !(WipIdentifier)
      }

renderFieldsDrawingSheetRevisionUsage :: Span.RenderedStrings -> WipFieldsDrawingSheetRevisionUsage -> Parts.FieldsDrawingSheetRevisionUsage
renderFieldsDrawingSheetRevisionUsage strings (WipFieldsDrawingSheetRevisionUsage field_sheetNumber) =
  Parts.FieldsDrawingSheetRevisionUsage (renderIdentifier strings field_sheetNumber)

type WipFieldsEdge = Parts.FieldsEdge
renderFieldsEdge :: Span.RenderedStrings -> WipFieldsEdge -> Parts.FieldsEdge
renderFieldsEdge _ value = value

type WipFieldsEdgeBasedWireframeModel = Parts.FieldsEdgeBasedWireframeModel
renderFieldsEdgeBasedWireframeModel :: Span.RenderedStrings -> WipFieldsEdgeBasedWireframeModel -> Parts.FieldsEdgeBasedWireframeModel
renderFieldsEdgeBasedWireframeModel _ value = value

type WipFieldsEdgeBasedWireframeShapeRepresentation = Parts.FieldsEdgeBasedWireframeShapeRepresentation
renderFieldsEdgeBasedWireframeShapeRepresentation :: Span.RenderedStrings -> WipFieldsEdgeBasedWireframeShapeRepresentation -> Parts.FieldsEdgeBasedWireframeShapeRepresentation
renderFieldsEdgeBasedWireframeShapeRepresentation _ value = value

type WipFieldsEdgeCurve = Parts.FieldsEdgeCurve
renderFieldsEdgeCurve :: Span.RenderedStrings -> WipFieldsEdgeCurve -> Parts.FieldsEdgeCurve
renderFieldsEdgeCurve _ value = value

type WipFieldsEdgeLoop = Parts.FieldsEdgeLoop
renderFieldsEdgeLoop :: Span.RenderedStrings -> WipFieldsEdgeLoop -> Parts.FieldsEdgeLoop
renderFieldsEdgeLoop _ value = value

type WipFieldsEdgeRound = Parts.FieldsEdgeRound
renderFieldsEdgeRound :: Span.RenderedStrings -> WipFieldsEdgeRound -> Parts.FieldsEdgeRound
renderFieldsEdgeRound _ value = value

data WipFieldsEffectivity
  = WipFieldsEffectivity
      { id :: !(WipIdentifier)
      }

renderFieldsEffectivity :: Span.RenderedStrings -> WipFieldsEffectivity -> Parts.FieldsEffectivity
renderFieldsEffectivity strings (WipFieldsEffectivity field_id) =
  Parts.FieldsEffectivity (renderIdentifier strings field_id)

type WipFieldsEffectivityAssignment = Parts.FieldsEffectivityAssignment
renderFieldsEffectivityAssignment :: Span.RenderedStrings -> WipFieldsEffectivityAssignment -> Parts.FieldsEffectivityAssignment
renderFieldsEffectivityAssignment _ value = value

type WipFieldsEffectivityContextAssignment = Parts.FieldsEffectivityContextAssignment
renderFieldsEffectivityContextAssignment :: Span.RenderedStrings -> WipFieldsEffectivityContextAssignment -> Parts.FieldsEffectivityContextAssignment
renderFieldsEffectivityContextAssignment _ value = value

data WipFieldsEffectivityContextRole
  = WipFieldsEffectivityContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsEffectivityContextRole :: Span.RenderedStrings -> WipFieldsEffectivityContextRole -> Parts.FieldsEffectivityContextRole
renderFieldsEffectivityContextRole strings (WipFieldsEffectivityContextRole field_name field_description) =
  Parts.FieldsEffectivityContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsEffectivityRelationship
  = WipFieldsEffectivityRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatedEffectivity :: !(M.Ref (Domain.Effectivity))
      , relatingEffectivity :: !(M.Ref (Domain.Effectivity))
      }

renderFieldsEffectivityRelationship :: Span.RenderedStrings -> WipFieldsEffectivityRelationship -> Parts.FieldsEffectivityRelationship
renderFieldsEffectivityRelationship strings (WipFieldsEffectivityRelationship field_name field_description field_relatedEffectivity field_relatingEffectivity) =
  Parts.FieldsEffectivityRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatedEffectivity) (field_relatingEffectivity)

type WipFieldsElectricCurrentMeasureWithUnit = Parts.FieldsElectricCurrentMeasureWithUnit
renderFieldsElectricCurrentMeasureWithUnit :: Span.RenderedStrings -> WipFieldsElectricCurrentMeasureWithUnit -> Parts.FieldsElectricCurrentMeasureWithUnit
renderFieldsElectricCurrentMeasureWithUnit _ value = value

type WipFieldsElectricCurrentUnit = Parts.FieldsElectricCurrentUnit
renderFieldsElectricCurrentUnit :: Span.RenderedStrings -> WipFieldsElectricCurrentUnit -> Parts.FieldsElectricCurrentUnit
renderFieldsElectricCurrentUnit _ value = value

type WipFieldsElementDelivery = Parts.FieldsElementDelivery
renderFieldsElementDelivery :: Span.RenderedStrings -> WipFieldsElementDelivery -> Parts.FieldsElementDelivery
renderFieldsElementDelivery _ value = value

type WipFieldsElementarySurface = Parts.FieldsElementarySurface
renderFieldsElementarySurface :: Span.RenderedStrings -> WipFieldsElementarySurface -> Parts.FieldsElementarySurface
renderFieldsElementarySurface _ value = value

type WipFieldsEllipse = Parts.FieldsEllipse
renderFieldsEllipse :: Span.RenderedStrings -> WipFieldsEllipse -> Parts.FieldsEllipse
renderFieldsEllipse _ value = value

type WipFieldsEnvironment = Parts.FieldsEnvironment
renderFieldsEnvironment :: Span.RenderedStrings -> WipFieldsEnvironment -> Parts.FieldsEnvironment
renderFieldsEnvironment _ value = value

type WipFieldsEqualsExpression = Parts.FieldsEqualsExpression
renderFieldsEqualsExpression :: Span.RenderedStrings -> WipFieldsEqualsExpression -> Parts.FieldsEqualsExpression
renderFieldsEqualsExpression _ value = value

type WipFieldsEvaluatedDegeneratePcurve = Parts.FieldsEvaluatedDegeneratePcurve
renderFieldsEvaluatedDegeneratePcurve :: Span.RenderedStrings -> WipFieldsEvaluatedDegeneratePcurve -> Parts.FieldsEvaluatedDegeneratePcurve
renderFieldsEvaluatedDegeneratePcurve _ value = value

data WipFieldsEventOccurrence
  = WipFieldsEventOccurrence
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsEventOccurrence :: Span.RenderedStrings -> WipFieldsEventOccurrence -> Parts.FieldsEventOccurrence
renderFieldsEventOccurrence strings (WipFieldsEventOccurrence field_id field_name field_description) =
  Parts.FieldsEventOccurrence (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsEventOccurrenceAssignment = Parts.FieldsEventOccurrenceAssignment
renderFieldsEventOccurrenceAssignment :: Span.RenderedStrings -> WipFieldsEventOccurrenceAssignment -> Parts.FieldsEventOccurrenceAssignment
renderFieldsEventOccurrenceAssignment _ value = value

type WipFieldsEventOccurrenceContextAssignment = Parts.FieldsEventOccurrenceContextAssignment
renderFieldsEventOccurrenceContextAssignment :: Span.RenderedStrings -> WipFieldsEventOccurrenceContextAssignment -> Parts.FieldsEventOccurrenceContextAssignment
renderFieldsEventOccurrenceContextAssignment _ value = value

data WipFieldsEventOccurrenceContextRole
  = WipFieldsEventOccurrenceContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsEventOccurrenceContextRole :: Span.RenderedStrings -> WipFieldsEventOccurrenceContextRole -> Parts.FieldsEventOccurrenceContextRole
renderFieldsEventOccurrenceContextRole strings (WipFieldsEventOccurrenceContextRole field_name field_description) =
  Parts.FieldsEventOccurrenceContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsEventOccurrenceRole
  = WipFieldsEventOccurrenceRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsEventOccurrenceRole :: Span.RenderedStrings -> WipFieldsEventOccurrenceRole -> Parts.FieldsEventOccurrenceRole
renderFieldsEventOccurrenceRole strings (WipFieldsEventOccurrenceRole field_name field_description) =
  Parts.FieldsEventOccurrenceRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsExclusiveProductConceptFeatureCategory = Parts.FieldsExclusiveProductConceptFeatureCategory
renderFieldsExclusiveProductConceptFeatureCategory :: Span.RenderedStrings -> WipFieldsExclusiveProductConceptFeatureCategory -> Parts.FieldsExclusiveProductConceptFeatureCategory
renderFieldsExclusiveProductConceptFeatureCategory _ value = value

type WipFieldsExecutedAction = Parts.FieldsExecutedAction
renderFieldsExecutedAction :: Span.RenderedStrings -> WipFieldsExecutedAction -> Parts.FieldsExecutedAction
renderFieldsExecutedAction _ value = value

type WipFieldsExpFunction = Parts.FieldsExpFunction
renderFieldsExpFunction :: Span.RenderedStrings -> WipFieldsExpFunction -> Parts.FieldsExpFunction
renderFieldsExpFunction _ value = value

type WipFieldsExpression = Parts.FieldsExpression
renderFieldsExpression :: Span.RenderedStrings -> WipFieldsExpression -> Parts.FieldsExpression
renderFieldsExpression _ value = value

type WipFieldsExpressionConversionBasedUnit = Parts.FieldsExpressionConversionBasedUnit
renderFieldsExpressionConversionBasedUnit :: Span.RenderedStrings -> WipFieldsExpressionConversionBasedUnit -> Parts.FieldsExpressionConversionBasedUnit
renderFieldsExpressionConversionBasedUnit _ value = value

type WipFieldsExtension = Parts.FieldsExtension
renderFieldsExtension :: Span.RenderedStrings -> WipFieldsExtension -> Parts.FieldsExtension
renderFieldsExtension _ value = value

type WipFieldsExternalIdentificationAssignment = Parts.FieldsExternalIdentificationAssignment
renderFieldsExternalIdentificationAssignment :: Span.RenderedStrings -> WipFieldsExternalIdentificationAssignment -> Parts.FieldsExternalIdentificationAssignment
renderFieldsExternalIdentificationAssignment _ value = value

data WipFieldsExternalSource
  = WipFieldsExternalSource
      { sourceId :: !(WipSourceItem)
      }

renderFieldsExternalSource :: Span.RenderedStrings -> WipFieldsExternalSource -> Parts.FieldsExternalSource
renderFieldsExternalSource strings (WipFieldsExternalSource field_sourceId) =
  Parts.FieldsExternalSource (renderSourceItem strings field_sourceId)

type WipFieldsExternallyDefinedCharacterGlyph = Parts.FieldsExternallyDefinedCharacterGlyph
renderFieldsExternallyDefinedCharacterGlyph :: Span.RenderedStrings -> WipFieldsExternallyDefinedCharacterGlyph -> Parts.FieldsExternallyDefinedCharacterGlyph
renderFieldsExternallyDefinedCharacterGlyph _ value = value

type WipFieldsExternallyDefinedClass = Parts.FieldsExternallyDefinedClass
renderFieldsExternallyDefinedClass :: Span.RenderedStrings -> WipFieldsExternallyDefinedClass -> Parts.FieldsExternallyDefinedClass
renderFieldsExternallyDefinedClass _ value = value

type WipFieldsExternallyDefinedCurveFont = Parts.FieldsExternallyDefinedCurveFont
renderFieldsExternallyDefinedCurveFont :: Span.RenderedStrings -> WipFieldsExternallyDefinedCurveFont -> Parts.FieldsExternallyDefinedCurveFont
renderFieldsExternallyDefinedCurveFont _ value = value

type WipFieldsExternallyDefinedDimensionDefinition = Parts.FieldsExternallyDefinedDimensionDefinition
renderFieldsExternallyDefinedDimensionDefinition :: Span.RenderedStrings -> WipFieldsExternallyDefinedDimensionDefinition -> Parts.FieldsExternallyDefinedDimensionDefinition
renderFieldsExternallyDefinedDimensionDefinition _ value = value

type WipFieldsExternallyDefinedFeatureDefinition = Parts.FieldsExternallyDefinedFeatureDefinition
renderFieldsExternallyDefinedFeatureDefinition :: Span.RenderedStrings -> WipFieldsExternallyDefinedFeatureDefinition -> Parts.FieldsExternallyDefinedFeatureDefinition
renderFieldsExternallyDefinedFeatureDefinition _ value = value

type WipFieldsExternallyDefinedGeneralProperty = Parts.FieldsExternallyDefinedGeneralProperty
renderFieldsExternallyDefinedGeneralProperty :: Span.RenderedStrings -> WipFieldsExternallyDefinedGeneralProperty -> Parts.FieldsExternallyDefinedGeneralProperty
renderFieldsExternallyDefinedGeneralProperty _ value = value

type WipFieldsExternallyDefinedHatchStyle = Parts.FieldsExternallyDefinedHatchStyle
renderFieldsExternallyDefinedHatchStyle :: Span.RenderedStrings -> WipFieldsExternallyDefinedHatchStyle -> Parts.FieldsExternallyDefinedHatchStyle
renderFieldsExternallyDefinedHatchStyle _ value = value

data WipFieldsExternallyDefinedItem
  = WipFieldsExternallyDefinedItem
      { itemId :: !(WipSourceItem)
      , source :: !(M.Ref (Domain.ExternalSource))
      }

renderFieldsExternallyDefinedItem :: Span.RenderedStrings -> WipFieldsExternallyDefinedItem -> Parts.FieldsExternallyDefinedItem
renderFieldsExternallyDefinedItem strings (WipFieldsExternallyDefinedItem field_itemId field_source) =
  Parts.FieldsExternallyDefinedItem (renderSourceItem strings field_itemId) (field_source)

data WipFieldsExternallyDefinedItemRelationship
  = WipFieldsExternallyDefinedItemRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingItem :: !(M.Ref (Domain.ExternallyDefinedItem))
      , relatedItem :: !(M.Ref (Domain.ExternallyDefinedItem))
      }

renderFieldsExternallyDefinedItemRelationship :: Span.RenderedStrings -> WipFieldsExternallyDefinedItemRelationship -> Parts.FieldsExternallyDefinedItemRelationship
renderFieldsExternallyDefinedItemRelationship strings (WipFieldsExternallyDefinedItemRelationship field_name field_description field_relatingItem field_relatedItem) =
  Parts.FieldsExternallyDefinedItemRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingItem) (field_relatedItem)

type WipFieldsExternallyDefinedStyle = Parts.FieldsExternallyDefinedStyle
renderFieldsExternallyDefinedStyle :: Span.RenderedStrings -> WipFieldsExternallyDefinedStyle -> Parts.FieldsExternallyDefinedStyle
renderFieldsExternallyDefinedStyle _ value = value

type WipFieldsExternallyDefinedSymbol = Parts.FieldsExternallyDefinedSymbol
renderFieldsExternallyDefinedSymbol :: Span.RenderedStrings -> WipFieldsExternallyDefinedSymbol -> Parts.FieldsExternallyDefinedSymbol
renderFieldsExternallyDefinedSymbol _ value = value

type WipFieldsExternallyDefinedTextFont = Parts.FieldsExternallyDefinedTextFont
renderFieldsExternallyDefinedTextFont :: Span.RenderedStrings -> WipFieldsExternallyDefinedTextFont -> Parts.FieldsExternallyDefinedTextFont
renderFieldsExternallyDefinedTextFont _ value = value

type WipFieldsExternallyDefinedTileStyle = Parts.FieldsExternallyDefinedTileStyle
renderFieldsExternallyDefinedTileStyle :: Span.RenderedStrings -> WipFieldsExternallyDefinedTileStyle -> Parts.FieldsExternallyDefinedTileStyle
renderFieldsExternallyDefinedTileStyle _ value = value

type WipFieldsExtrudedAreaSolid = Parts.FieldsExtrudedAreaSolid
renderFieldsExtrudedAreaSolid :: Span.RenderedStrings -> WipFieldsExtrudedAreaSolid -> Parts.FieldsExtrudedAreaSolid
renderFieldsExtrudedAreaSolid _ value = value

type WipFieldsExtrudedFaceSolid = Parts.FieldsExtrudedFaceSolid
renderFieldsExtrudedFaceSolid :: Span.RenderedStrings -> WipFieldsExtrudedFaceSolid -> Parts.FieldsExtrudedFaceSolid
renderFieldsExtrudedFaceSolid _ value = value

type WipFieldsFace = Parts.FieldsFace
renderFieldsFace :: Span.RenderedStrings -> WipFieldsFace -> Parts.FieldsFace
renderFieldsFace _ value = value

type WipFieldsFaceBasedSurfaceModel = Parts.FieldsFaceBasedSurfaceModel
renderFieldsFaceBasedSurfaceModel :: Span.RenderedStrings -> WipFieldsFaceBasedSurfaceModel -> Parts.FieldsFaceBasedSurfaceModel
renderFieldsFaceBasedSurfaceModel _ value = value

type WipFieldsFaceBound = Parts.FieldsFaceBound
renderFieldsFaceBound :: Span.RenderedStrings -> WipFieldsFaceBound -> Parts.FieldsFaceBound
renderFieldsFaceBound _ value = value

type WipFieldsFaceOuterBound = Parts.FieldsFaceOuterBound
renderFieldsFaceOuterBound :: Span.RenderedStrings -> WipFieldsFaceOuterBound -> Parts.FieldsFaceOuterBound
renderFieldsFaceOuterBound _ value = value

type WipFieldsFaceShapeRepresentation = Parts.FieldsFaceShapeRepresentation
renderFieldsFaceShapeRepresentation :: Span.RenderedStrings -> WipFieldsFaceShapeRepresentation -> Parts.FieldsFaceShapeRepresentation
renderFieldsFaceShapeRepresentation _ value = value

type WipFieldsFaceSurface = Parts.FieldsFaceSurface
renderFieldsFaceSurface :: Span.RenderedStrings -> WipFieldsFaceSurface -> Parts.FieldsFaceSurface
renderFieldsFaceSurface _ value = value

type WipFieldsFacetedBrep = Parts.FieldsFacetedBrep
renderFieldsFacetedBrep :: Span.RenderedStrings -> WipFieldsFacetedBrep -> Parts.FieldsFacetedBrep
renderFieldsFacetedBrep _ value = value

type WipFieldsFacetedBrepShapeRepresentation = Parts.FieldsFacetedBrepShapeRepresentation
renderFieldsFacetedBrepShapeRepresentation :: Span.RenderedStrings -> WipFieldsFacetedBrepShapeRepresentation -> Parts.FieldsFacetedBrepShapeRepresentation
renderFieldsFacetedBrepShapeRepresentation _ value = value

type WipFieldsFeatureComponentDefinition = Parts.FieldsFeatureComponentDefinition
renderFieldsFeatureComponentDefinition :: Span.RenderedStrings -> WipFieldsFeatureComponentDefinition -> Parts.FieldsFeatureComponentDefinition
renderFieldsFeatureComponentDefinition _ value = value

type WipFieldsFeatureComponentRelationship = Parts.FieldsFeatureComponentRelationship
renderFieldsFeatureComponentRelationship :: Span.RenderedStrings -> WipFieldsFeatureComponentRelationship -> Parts.FieldsFeatureComponentRelationship
renderFieldsFeatureComponentRelationship _ value = value

type WipFieldsFeatureDefinition = Parts.FieldsFeatureDefinition
renderFieldsFeatureDefinition :: Span.RenderedStrings -> WipFieldsFeatureDefinition -> Parts.FieldsFeatureDefinition
renderFieldsFeatureDefinition _ value = value

type WipFieldsFeatureInPanel = Parts.FieldsFeatureInPanel
renderFieldsFeatureInPanel :: Span.RenderedStrings -> WipFieldsFeatureInPanel -> Parts.FieldsFeatureInPanel
renderFieldsFeatureInPanel _ value = value

type WipFieldsFeaturePattern = Parts.FieldsFeaturePattern
renderFieldsFeaturePattern :: Span.RenderedStrings -> WipFieldsFeaturePattern -> Parts.FieldsFeaturePattern
renderFieldsFeaturePattern _ value = value

type WipFieldsFeaturedShape = Parts.FieldsFeaturedShape
renderFieldsFeaturedShape :: Span.RenderedStrings -> WipFieldsFeaturedShape -> Parts.FieldsFeaturedShape
renderFieldsFeaturedShape _ value = value

data WipFieldsFillAreaStyle
  = WipFieldsFillAreaStyle
      { name :: !(WipLabel)
      , fillStyles :: !(S.SmallArray (Domain.FillStyleSelect))
      }

renderFieldsFillAreaStyle :: Span.RenderedStrings -> WipFieldsFillAreaStyle -> Parts.FieldsFillAreaStyle
renderFieldsFillAreaStyle strings (WipFieldsFillAreaStyle field_name field_fillStyles) =
  Parts.FieldsFillAreaStyle (renderLabel strings field_name) (field_fillStyles)

data WipFieldsFillAreaStyleColour
  = WipFieldsFillAreaStyleColour
      { name :: !(WipLabel)
      , fillColour :: !(M.Ref (Domain.Colour))
      }

renderFieldsFillAreaStyleColour :: Span.RenderedStrings -> WipFieldsFillAreaStyleColour -> Parts.FieldsFillAreaStyleColour
renderFieldsFillAreaStyleColour strings (WipFieldsFillAreaStyleColour field_name field_fillColour) =
  Parts.FieldsFillAreaStyleColour (renderLabel strings field_name) (field_fillColour)

type WipFieldsFillAreaStyleHatching = Parts.FieldsFillAreaStyleHatching
renderFieldsFillAreaStyleHatching :: Span.RenderedStrings -> WipFieldsFillAreaStyleHatching -> Parts.FieldsFillAreaStyleHatching
renderFieldsFillAreaStyleHatching _ value = value

type WipFieldsFillAreaStyleTileSymbolWithStyle = Parts.FieldsFillAreaStyleTileSymbolWithStyle
renderFieldsFillAreaStyleTileSymbolWithStyle :: Span.RenderedStrings -> WipFieldsFillAreaStyleTileSymbolWithStyle -> Parts.FieldsFillAreaStyleTileSymbolWithStyle
renderFieldsFillAreaStyleTileSymbolWithStyle _ value = value

type WipFieldsFillAreaStyleTiles = Parts.FieldsFillAreaStyleTiles
renderFieldsFillAreaStyleTiles :: Span.RenderedStrings -> WipFieldsFillAreaStyleTiles -> Parts.FieldsFillAreaStyleTiles
renderFieldsFillAreaStyleTiles _ value = value

type WipFieldsFillet = Parts.FieldsFillet
renderFieldsFillet :: Span.RenderedStrings -> WipFieldsFillet -> Parts.FieldsFillet
renderFieldsFillet _ value = value

type WipFieldsFlatnessTolerance = Parts.FieldsFlatnessTolerance
renderFieldsFlatnessTolerance :: Span.RenderedStrings -> WipFieldsFlatnessTolerance -> Parts.FieldsFlatnessTolerance
renderFieldsFlatnessTolerance _ value = value

type WipFieldsFormatFunction = Parts.FieldsFormatFunction
renderFieldsFormatFunction :: Span.RenderedStrings -> WipFieldsFormatFunction -> Parts.FieldsFormatFunction
renderFieldsFormatFunction _ value = value

type WipFieldsFoundedItem = Parts.FieldsFoundedItem
renderFieldsFoundedItem :: Span.RenderedStrings -> WipFieldsFoundedItem -> Parts.FieldsFoundedItem
renderFieldsFoundedItem _ value = value

type WipFieldsFoundedKinematicPath = Parts.FieldsFoundedKinematicPath
renderFieldsFoundedKinematicPath :: Span.RenderedStrings -> WipFieldsFoundedKinematicPath -> Parts.FieldsFoundedKinematicPath
renderFieldsFoundedKinematicPath _ value = value

type WipFieldsFullyConstrainedPair = Parts.FieldsFullyConstrainedPair
renderFieldsFullyConstrainedPair :: Span.RenderedStrings -> WipFieldsFullyConstrainedPair -> Parts.FieldsFullyConstrainedPair
renderFieldsFullyConstrainedPair _ value = value

data WipFieldsFunctionallyDefinedTransformation
  = WipFieldsFunctionallyDefinedTransformation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsFunctionallyDefinedTransformation :: Span.RenderedStrings -> WipFieldsFunctionallyDefinedTransformation -> Parts.FieldsFunctionallyDefinedTransformation
renderFieldsFunctionallyDefinedTransformation strings (WipFieldsFunctionallyDefinedTransformation field_name field_description) =
  Parts.FieldsFunctionallyDefinedTransformation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsGearPair = Parts.FieldsGearPair
renderFieldsGearPair :: Span.RenderedStrings -> WipFieldsGearPair -> Parts.FieldsGearPair
renderFieldsGearPair _ value = value

type WipFieldsGearPairRange = Parts.FieldsGearPairRange
renderFieldsGearPairRange :: Span.RenderedStrings -> WipFieldsGearPairRange -> Parts.FieldsGearPairRange
renderFieldsGearPairRange _ value = value

type WipFieldsGearPairValue = Parts.FieldsGearPairValue
renderFieldsGearPairValue :: Span.RenderedStrings -> WipFieldsGearPairValue -> Parts.FieldsGearPairValue
renderFieldsGearPairValue _ value = value

type WipFieldsGeneralFeature = Parts.FieldsGeneralFeature
renderFieldsGeneralFeature :: Span.RenderedStrings -> WipFieldsGeneralFeature -> Parts.FieldsGeneralFeature
renderFieldsGeneralFeature _ value = value

type WipFieldsGeneralMaterialProperty = Parts.FieldsGeneralMaterialProperty
renderFieldsGeneralMaterialProperty :: Span.RenderedStrings -> WipFieldsGeneralMaterialProperty -> Parts.FieldsGeneralMaterialProperty
renderFieldsGeneralMaterialProperty _ value = value

data WipFieldsGeneralProperty
  = WipFieldsGeneralProperty
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsGeneralProperty :: Span.RenderedStrings -> WipFieldsGeneralProperty -> Parts.FieldsGeneralProperty
renderFieldsGeneralProperty strings (WipFieldsGeneralProperty field_id field_name field_description) =
  Parts.FieldsGeneralProperty (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsGeneralPropertyAssociation
  = WipFieldsGeneralPropertyAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , baseDefinition :: !(M.Ref (Domain.GeneralProperty))
      , derivedDefinition :: !(Domain.DerivedPropertySelect)
      }

renderFieldsGeneralPropertyAssociation :: Span.RenderedStrings -> WipFieldsGeneralPropertyAssociation -> Parts.FieldsGeneralPropertyAssociation
renderFieldsGeneralPropertyAssociation strings (WipFieldsGeneralPropertyAssociation field_name field_description field_baseDefinition field_derivedDefinition) =
  Parts.FieldsGeneralPropertyAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_baseDefinition) (field_derivedDefinition)

data WipFieldsGeneralPropertyRelationship
  = WipFieldsGeneralPropertyRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProperty :: !(M.Ref (Domain.GeneralProperty))
      , relatedProperty :: !(M.Ref (Domain.GeneralProperty))
      }

renderFieldsGeneralPropertyRelationship :: Span.RenderedStrings -> WipFieldsGeneralPropertyRelationship -> Parts.FieldsGeneralPropertyRelationship
renderFieldsGeneralPropertyRelationship strings (WipFieldsGeneralPropertyRelationship field_name field_description field_relatingProperty field_relatedProperty) =
  Parts.FieldsGeneralPropertyRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProperty) (field_relatedProperty)

type WipFieldsGenericCharacterGlyphSymbol = Parts.FieldsGenericCharacterGlyphSymbol
renderFieldsGenericCharacterGlyphSymbol :: Span.RenderedStrings -> WipFieldsGenericCharacterGlyphSymbol -> Parts.FieldsGenericCharacterGlyphSymbol
renderFieldsGenericCharacterGlyphSymbol _ value = value

type WipFieldsGenericExpression = Parts.FieldsGenericExpression
renderFieldsGenericExpression :: Span.RenderedStrings -> WipFieldsGenericExpression -> Parts.FieldsGenericExpression
renderFieldsGenericExpression _ value = value

type WipFieldsGenericLiteral = Parts.FieldsGenericLiteral
renderFieldsGenericLiteral :: Span.RenderedStrings -> WipFieldsGenericLiteral -> Parts.FieldsGenericLiteral
renderFieldsGenericLiteral _ value = value

type WipFieldsGenericVariable = Parts.FieldsGenericVariable
renderFieldsGenericVariable :: Span.RenderedStrings -> WipFieldsGenericVariable -> Parts.FieldsGenericVariable
renderFieldsGenericVariable _ value = value

type WipFieldsGeometricAlignment = Parts.FieldsGeometricAlignment
renderFieldsGeometricAlignment :: Span.RenderedStrings -> WipFieldsGeometricAlignment -> Parts.FieldsGeometricAlignment
renderFieldsGeometricAlignment _ value = value

type WipFieldsGeometricCurveSet = Parts.FieldsGeometricCurveSet
renderFieldsGeometricCurveSet :: Span.RenderedStrings -> WipFieldsGeometricCurveSet -> Parts.FieldsGeometricCurveSet
renderFieldsGeometricCurveSet _ value = value

type WipFieldsGeometricIntersection = Parts.FieldsGeometricIntersection
renderFieldsGeometricIntersection :: Span.RenderedStrings -> WipFieldsGeometricIntersection -> Parts.FieldsGeometricIntersection
renderFieldsGeometricIntersection _ value = value

type WipFieldsGeometricItemSpecificUsage = Parts.FieldsGeometricItemSpecificUsage
renderFieldsGeometricItemSpecificUsage :: Span.RenderedStrings -> WipFieldsGeometricItemSpecificUsage -> Parts.FieldsGeometricItemSpecificUsage
renderFieldsGeometricItemSpecificUsage _ value = value

type WipFieldsGeometricRepresentationContext = Parts.FieldsGeometricRepresentationContext
renderFieldsGeometricRepresentationContext :: Span.RenderedStrings -> WipFieldsGeometricRepresentationContext -> Parts.FieldsGeometricRepresentationContext
renderFieldsGeometricRepresentationContext _ value = value

type WipFieldsGeometricRepresentationItem = Parts.FieldsGeometricRepresentationItem
renderFieldsGeometricRepresentationItem :: Span.RenderedStrings -> WipFieldsGeometricRepresentationItem -> Parts.FieldsGeometricRepresentationItem
renderFieldsGeometricRepresentationItem _ value = value

type WipFieldsGeometricSet = Parts.FieldsGeometricSet
renderFieldsGeometricSet :: Span.RenderedStrings -> WipFieldsGeometricSet -> Parts.FieldsGeometricSet
renderFieldsGeometricSet _ value = value

data WipFieldsGeometricTolerance
  = WipFieldsGeometricTolerance
      { name :: !(WipLabel)
      , description :: !(WipText)
      , magnitude :: !(M.Ref (Domain.MeasureWithUnit))
      , tolerancedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderFieldsGeometricTolerance :: Span.RenderedStrings -> WipFieldsGeometricTolerance -> Parts.FieldsGeometricTolerance
renderFieldsGeometricTolerance strings (WipFieldsGeometricTolerance field_name field_description field_magnitude field_tolerancedShapeAspect) =
  Parts.FieldsGeometricTolerance (renderLabel strings field_name) (renderText strings field_description) (field_magnitude) (field_tolerancedShapeAspect)

data WipFieldsGeometricToleranceRelationship
  = WipFieldsGeometricToleranceRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingGeometricTolerance :: !(M.Ref (Domain.GeometricTolerance))
      , relatedGeometricTolerance :: !(M.Ref (Domain.GeometricTolerance))
      }

renderFieldsGeometricToleranceRelationship :: Span.RenderedStrings -> WipFieldsGeometricToleranceRelationship -> Parts.FieldsGeometricToleranceRelationship
renderFieldsGeometricToleranceRelationship strings (WipFieldsGeometricToleranceRelationship field_name field_description field_relatingGeometricTolerance field_relatedGeometricTolerance) =
  Parts.FieldsGeometricToleranceRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingGeometricTolerance) (field_relatedGeometricTolerance)

type WipFieldsGeometricToleranceWithDatumReference = Parts.FieldsGeometricToleranceWithDatumReference
renderFieldsGeometricToleranceWithDatumReference :: Span.RenderedStrings -> WipFieldsGeometricToleranceWithDatumReference -> Parts.FieldsGeometricToleranceWithDatumReference
renderFieldsGeometricToleranceWithDatumReference _ value = value

type WipFieldsGeometricToleranceWithDefinedUnit = Parts.FieldsGeometricToleranceWithDefinedUnit
renderFieldsGeometricToleranceWithDefinedUnit :: Span.RenderedStrings -> WipFieldsGeometricToleranceWithDefinedUnit -> Parts.FieldsGeometricToleranceWithDefinedUnit
renderFieldsGeometricToleranceWithDefinedUnit _ value = value

type WipFieldsGeometricalToleranceCallout = Parts.FieldsGeometricalToleranceCallout
renderFieldsGeometricalToleranceCallout :: Span.RenderedStrings -> WipFieldsGeometricalToleranceCallout -> Parts.FieldsGeometricalToleranceCallout
renderFieldsGeometricalToleranceCallout _ value = value

type WipFieldsGeometricallyBounded2DWireframeRepresentation = Parts.FieldsGeometricallyBounded2DWireframeRepresentation
renderFieldsGeometricallyBounded2DWireframeRepresentation :: Span.RenderedStrings -> WipFieldsGeometricallyBounded2DWireframeRepresentation -> Parts.FieldsGeometricallyBounded2DWireframeRepresentation
renderFieldsGeometricallyBounded2DWireframeRepresentation _ value = value

type WipFieldsGeometricallyBoundedSurfaceShapeRepresentation = Parts.FieldsGeometricallyBoundedSurfaceShapeRepresentation
renderFieldsGeometricallyBoundedSurfaceShapeRepresentation :: Span.RenderedStrings -> WipFieldsGeometricallyBoundedSurfaceShapeRepresentation -> Parts.FieldsGeometricallyBoundedSurfaceShapeRepresentation
renderFieldsGeometricallyBoundedSurfaceShapeRepresentation _ value = value

type WipFieldsGeometricallyBoundedWireframeShapeRepresentation = Parts.FieldsGeometricallyBoundedWireframeShapeRepresentation
renderFieldsGeometricallyBoundedWireframeShapeRepresentation :: Span.RenderedStrings -> WipFieldsGeometricallyBoundedWireframeShapeRepresentation -> Parts.FieldsGeometricallyBoundedWireframeShapeRepresentation
renderFieldsGeometricallyBoundedWireframeShapeRepresentation _ value = value

type WipFieldsGlobalUncertaintyAssignedContext = Parts.FieldsGlobalUncertaintyAssignedContext
renderFieldsGlobalUncertaintyAssignedContext :: Span.RenderedStrings -> WipFieldsGlobalUncertaintyAssignedContext -> Parts.FieldsGlobalUncertaintyAssignedContext
renderFieldsGlobalUncertaintyAssignedContext _ value = value

type WipFieldsGlobalUnitAssignedContext = Parts.FieldsGlobalUnitAssignedContext
renderFieldsGlobalUnitAssignedContext :: Span.RenderedStrings -> WipFieldsGlobalUnitAssignedContext -> Parts.FieldsGlobalUnitAssignedContext
renderFieldsGlobalUnitAssignedContext _ value = value

data WipFieldsGroup
  = WipFieldsGroup
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsGroup :: Span.RenderedStrings -> WipFieldsGroup -> Parts.FieldsGroup
renderFieldsGroup strings (WipFieldsGroup field_name field_description) =
  Parts.FieldsGroup (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsGroupAssignment = Parts.FieldsGroupAssignment
renderFieldsGroupAssignment :: Span.RenderedStrings -> WipFieldsGroupAssignment -> Parts.FieldsGroupAssignment
renderFieldsGroupAssignment _ value = value

data WipFieldsGroupRelationship
  = WipFieldsGroupRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingGroup :: !(M.Ref (Domain.Group))
      , relatedGroup :: !(M.Ref (Domain.Group))
      }

renderFieldsGroupRelationship :: Span.RenderedStrings -> WipFieldsGroupRelationship -> Parts.FieldsGroupRelationship
renderFieldsGroupRelationship strings (WipFieldsGroupRelationship field_name field_description field_relatingGroup field_relatedGroup) =
  Parts.FieldsGroupRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingGroup) (field_relatedGroup)

type WipFieldsHalfSpaceSolid = Parts.FieldsHalfSpaceSolid
renderFieldsHalfSpaceSolid :: Span.RenderedStrings -> WipFieldsHalfSpaceSolid -> Parts.FieldsHalfSpaceSolid
renderFieldsHalfSpaceSolid _ value = value

type WipFieldsHardnessRepresentation = Parts.FieldsHardnessRepresentation
renderFieldsHardnessRepresentation :: Span.RenderedStrings -> WipFieldsHardnessRepresentation -> Parts.FieldsHardnessRepresentation
renderFieldsHardnessRepresentation _ value = value

type WipFieldsHiddenElementOverRidingStyledItem = Parts.FieldsHiddenElementOverRidingStyledItem
renderFieldsHiddenElementOverRidingStyledItem :: Span.RenderedStrings -> WipFieldsHiddenElementOverRidingStyledItem -> Parts.FieldsHiddenElementOverRidingStyledItem
renderFieldsHiddenElementOverRidingStyledItem _ value = value

type WipFieldsHoleBottom = Parts.FieldsHoleBottom
renderFieldsHoleBottom :: Span.RenderedStrings -> WipFieldsHoleBottom -> Parts.FieldsHoleBottom
renderFieldsHoleBottom _ value = value

type WipFieldsHoleInPanel = Parts.FieldsHoleInPanel
renderFieldsHoleInPanel :: Span.RenderedStrings -> WipFieldsHoleInPanel -> Parts.FieldsHoleInPanel
renderFieldsHoleInPanel _ value = value

type WipFieldsHomokineticPair = Parts.FieldsHomokineticPair
renderFieldsHomokineticPair :: Span.RenderedStrings -> WipFieldsHomokineticPair -> Parts.FieldsHomokineticPair
renderFieldsHomokineticPair _ value = value

type WipFieldsHyperbola = Parts.FieldsHyperbola
renderFieldsHyperbola :: Span.RenderedStrings -> WipFieldsHyperbola -> Parts.FieldsHyperbola
renderFieldsHyperbola _ value = value

data WipFieldsIdAttribute
  = WipFieldsIdAttribute
      { attributeValue :: !(WipIdentifier)
      , identifiedItem :: !(Domain.IdAttributeSelect)
      }

renderFieldsIdAttribute :: Span.RenderedStrings -> WipFieldsIdAttribute -> Parts.FieldsIdAttribute
renderFieldsIdAttribute strings (WipFieldsIdAttribute field_attributeValue field_identifiedItem) =
  Parts.FieldsIdAttribute (renderIdentifier strings field_attributeValue) (field_identifiedItem)

data WipFieldsIdentificationAssignment
  = WipFieldsIdentificationAssignment
      { assignedId :: !(WipIdentifier)
      , role_ :: !(M.Ref (Domain.IdentificationRole))
      }

renderFieldsIdentificationAssignment :: Span.RenderedStrings -> WipFieldsIdentificationAssignment -> Parts.FieldsIdentificationAssignment
renderFieldsIdentificationAssignment strings (WipFieldsIdentificationAssignment field_assignedId field_role_) =
  Parts.FieldsIdentificationAssignment (renderIdentifier strings field_assignedId) (field_role_)

data WipFieldsIdentificationRole
  = WipFieldsIdentificationRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsIdentificationRole :: Span.RenderedStrings -> WipFieldsIdentificationRole -> Parts.FieldsIdentificationRole
renderFieldsIdentificationRole strings (WipFieldsIdentificationRole field_name field_description) =
  Parts.FieldsIdentificationRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsInclusionProductConceptFeature = Parts.FieldsInclusionProductConceptFeature
renderFieldsInclusionProductConceptFeature :: Span.RenderedStrings -> WipFieldsInclusionProductConceptFeature -> Parts.FieldsInclusionProductConceptFeature
renderFieldsInclusionProductConceptFeature _ value = value

type WipFieldsIndexExpression = Parts.FieldsIndexExpression
renderFieldsIndexExpression :: Span.RenderedStrings -> WipFieldsIndexExpression -> Parts.FieldsIndexExpression
renderFieldsIndexExpression _ value = value

type WipFieldsInitialState = Parts.FieldsInitialState
renderFieldsInitialState :: Span.RenderedStrings -> WipFieldsInitialState -> Parts.FieldsInitialState
renderFieldsInitialState _ value = value

type WipFieldsInstancedFeature = Parts.FieldsInstancedFeature
renderFieldsInstancedFeature :: Span.RenderedStrings -> WipFieldsInstancedFeature -> Parts.FieldsInstancedFeature
renderFieldsInstancedFeature _ value = value

type WipFieldsIntLiteral = Parts.FieldsIntLiteral
renderFieldsIntLiteral :: Span.RenderedStrings -> WipFieldsIntLiteral -> Parts.FieldsIntLiteral
renderFieldsIntLiteral _ value = value

type WipFieldsIntNumericVariable = Parts.FieldsIntNumericVariable
renderFieldsIntNumericVariable :: Span.RenderedStrings -> WipFieldsIntNumericVariable -> Parts.FieldsIntNumericVariable
renderFieldsIntNumericVariable _ value = value

type WipFieldsIntValueFunction = Parts.FieldsIntValueFunction
renderFieldsIntValueFunction :: Span.RenderedStrings -> WipFieldsIntValueFunction -> Parts.FieldsIntValueFunction
renderFieldsIntValueFunction _ value = value

type WipFieldsIntegerDefinedFunction = Parts.FieldsIntegerDefinedFunction
renderFieldsIntegerDefinedFunction :: Span.RenderedStrings -> WipFieldsIntegerDefinedFunction -> Parts.FieldsIntegerDefinedFunction
renderFieldsIntegerDefinedFunction _ value = value

type WipFieldsInterpolatedConfigurationSequence = Parts.FieldsInterpolatedConfigurationSequence
renderFieldsInterpolatedConfigurationSequence :: Span.RenderedStrings -> WipFieldsInterpolatedConfigurationSequence -> Parts.FieldsInterpolatedConfigurationSequence
renderFieldsInterpolatedConfigurationSequence _ value = value

type WipFieldsIntersectionCurve = Parts.FieldsIntersectionCurve
renderFieldsIntersectionCurve :: Span.RenderedStrings -> WipFieldsIntersectionCurve -> Parts.FieldsIntersectionCurve
renderFieldsIntersectionCurve _ value = value

type WipFieldsIntervalExpression = Parts.FieldsIntervalExpression
renderFieldsIntervalExpression :: Span.RenderedStrings -> WipFieldsIntervalExpression -> Parts.FieldsIntervalExpression
renderFieldsIntervalExpression _ value = value

type WipFieldsInvisibility = Parts.FieldsInvisibility
renderFieldsInvisibility :: Span.RenderedStrings -> WipFieldsInvisibility -> Parts.FieldsInvisibility
renderFieldsInvisibility _ value = value

data WipFieldsItemDefinedTransformation
  = WipFieldsItemDefinedTransformation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , transformItem1 :: !(M.Ref (Domain.RepresentationItem))
      , transformItem2 :: !(M.Ref (Domain.RepresentationItem))
      }

renderFieldsItemDefinedTransformation :: Span.RenderedStrings -> WipFieldsItemDefinedTransformation -> Parts.FieldsItemDefinedTransformation
renderFieldsItemDefinedTransformation strings (WipFieldsItemDefinedTransformation field_name field_description field_transformItem1 field_transformItem2) =
  Parts.FieldsItemDefinedTransformation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_transformItem1) (field_transformItem2)

data WipFieldsItemIdentifiedRepresentationUsage
  = WipFieldsItemIdentifiedRepresentationUsage
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.RepresentedDefinition)
      , usedRepresentation :: !(M.Ref (Domain.Representation))
      , identifiedItem :: !(M.Ref (Domain.RepresentationItem))
      }

renderFieldsItemIdentifiedRepresentationUsage :: Span.RenderedStrings -> WipFieldsItemIdentifiedRepresentationUsage -> Parts.FieldsItemIdentifiedRepresentationUsage
renderFieldsItemIdentifiedRepresentationUsage strings (WipFieldsItemIdentifiedRepresentationUsage field_name field_description field_definition field_usedRepresentation field_identifiedItem) =
  Parts.FieldsItemIdentifiedRepresentationUsage (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition) (field_usedRepresentation) (field_identifiedItem)

type WipFieldsJoggle = Parts.FieldsJoggle
renderFieldsJoggle :: Span.RenderedStrings -> WipFieldsJoggle -> Parts.FieldsJoggle
renderFieldsJoggle _ value = value

type WipFieldsJoggleTermination = Parts.FieldsJoggleTermination
renderFieldsJoggleTermination :: Span.RenderedStrings -> WipFieldsJoggleTermination -> Parts.FieldsJoggleTermination
renderFieldsJoggleTermination _ value = value

type WipFieldsKinematicAnalysisConsistency = Parts.FieldsKinematicAnalysisConsistency
renderFieldsKinematicAnalysisConsistency :: Span.RenderedStrings -> WipFieldsKinematicAnalysisConsistency -> Parts.FieldsKinematicAnalysisConsistency
renderFieldsKinematicAnalysisConsistency _ value = value

type WipFieldsKinematicAnalysisResult = Parts.FieldsKinematicAnalysisResult
renderFieldsKinematicAnalysisResult :: Span.RenderedStrings -> WipFieldsKinematicAnalysisResult -> Parts.FieldsKinematicAnalysisResult
renderFieldsKinematicAnalysisResult _ value = value

type WipFieldsKinematicControl = Parts.FieldsKinematicControl
renderFieldsKinematicControl :: Span.RenderedStrings -> WipFieldsKinematicControl -> Parts.FieldsKinematicControl
renderFieldsKinematicControl _ value = value

type WipFieldsKinematicFrameBackgroundRepresentation = Parts.FieldsKinematicFrameBackgroundRepresentation
renderFieldsKinematicFrameBackgroundRepresentation :: Span.RenderedStrings -> WipFieldsKinematicFrameBackgroundRepresentation -> Parts.FieldsKinematicFrameBackgroundRepresentation
renderFieldsKinematicFrameBackgroundRepresentation _ value = value

type WipFieldsKinematicFrameBackgroundRepresentationAssociation = Parts.FieldsKinematicFrameBackgroundRepresentationAssociation
renderFieldsKinematicFrameBackgroundRepresentationAssociation :: Span.RenderedStrings -> WipFieldsKinematicFrameBackgroundRepresentationAssociation -> Parts.FieldsKinematicFrameBackgroundRepresentationAssociation
renderFieldsKinematicFrameBackgroundRepresentationAssociation _ value = value

type WipFieldsKinematicFrameBasedTransformation = Parts.FieldsKinematicFrameBasedTransformation
renderFieldsKinematicFrameBasedTransformation :: Span.RenderedStrings -> WipFieldsKinematicFrameBasedTransformation -> Parts.FieldsKinematicFrameBasedTransformation
renderFieldsKinematicFrameBasedTransformation _ value = value

type WipFieldsKinematicGroundRepresentation = Parts.FieldsKinematicGroundRepresentation
renderFieldsKinematicGroundRepresentation :: Span.RenderedStrings -> WipFieldsKinematicGroundRepresentation -> Parts.FieldsKinematicGroundRepresentation
renderFieldsKinematicGroundRepresentation _ value = value

type WipFieldsKinematicJoint = Parts.FieldsKinematicJoint
renderFieldsKinematicJoint :: Span.RenderedStrings -> WipFieldsKinematicJoint -> Parts.FieldsKinematicJoint
renderFieldsKinematicJoint _ value = value

type WipFieldsKinematicLink = Parts.FieldsKinematicLink
renderFieldsKinematicLink :: Span.RenderedStrings -> WipFieldsKinematicLink -> Parts.FieldsKinematicLink
renderFieldsKinematicLink _ value = value

type WipFieldsKinematicLinkRepresentation = Parts.FieldsKinematicLinkRepresentation
renderFieldsKinematicLinkRepresentation :: Span.RenderedStrings -> WipFieldsKinematicLinkRepresentation -> Parts.FieldsKinematicLinkRepresentation
renderFieldsKinematicLinkRepresentation _ value = value

type WipFieldsKinematicLinkRepresentationAssociation = Parts.FieldsKinematicLinkRepresentationAssociation
renderFieldsKinematicLinkRepresentationAssociation :: Span.RenderedStrings -> WipFieldsKinematicLinkRepresentationAssociation -> Parts.FieldsKinematicLinkRepresentationAssociation
renderFieldsKinematicLinkRepresentationAssociation _ value = value

type WipFieldsKinematicLinkRepresentationRelation = Parts.FieldsKinematicLinkRepresentationRelation
renderFieldsKinematicLinkRepresentationRelation :: Span.RenderedStrings -> WipFieldsKinematicLinkRepresentationRelation -> Parts.FieldsKinematicLinkRepresentationRelation
renderFieldsKinematicLinkRepresentationRelation _ value = value

type WipFieldsKinematicPair = Parts.FieldsKinematicPair
renderFieldsKinematicPair :: Span.RenderedStrings -> WipFieldsKinematicPair -> Parts.FieldsKinematicPair
renderFieldsKinematicPair _ value = value

type WipFieldsKinematicPath = Parts.FieldsKinematicPath
renderFieldsKinematicPath :: Span.RenderedStrings -> WipFieldsKinematicPath -> Parts.FieldsKinematicPath
renderFieldsKinematicPath _ value = value

type WipFieldsKinematicPropertyDefinition = Parts.FieldsKinematicPropertyDefinition
renderFieldsKinematicPropertyDefinition :: Span.RenderedStrings -> WipFieldsKinematicPropertyDefinition -> Parts.FieldsKinematicPropertyDefinition
renderFieldsKinematicPropertyDefinition _ value = value

type WipFieldsKinematicPropertyRepresentationRelation = Parts.FieldsKinematicPropertyRepresentationRelation
renderFieldsKinematicPropertyRepresentationRelation :: Span.RenderedStrings -> WipFieldsKinematicPropertyRepresentationRelation -> Parts.FieldsKinematicPropertyRepresentationRelation
renderFieldsKinematicPropertyRepresentationRelation _ value = value

type WipFieldsKinematicStructure = Parts.FieldsKinematicStructure
renderFieldsKinematicStructure :: Span.RenderedStrings -> WipFieldsKinematicStructure -> Parts.FieldsKinematicStructure
renderFieldsKinematicStructure _ value = value

type WipFieldsKnownSource = Parts.FieldsKnownSource
renderFieldsKnownSource :: Span.RenderedStrings -> WipFieldsKnownSource -> Parts.FieldsKnownSource
renderFieldsKnownSource _ value = value

type WipFieldsLanguage = Parts.FieldsLanguage
renderFieldsLanguage :: Span.RenderedStrings -> WipFieldsLanguage -> Parts.FieldsLanguage
renderFieldsLanguage _ value = value

type WipFieldsLanguageAssignment = Parts.FieldsLanguageAssignment
renderFieldsLanguageAssignment :: Span.RenderedStrings -> WipFieldsLanguageAssignment -> Parts.FieldsLanguageAssignment
renderFieldsLanguageAssignment _ value = value

type WipFieldsLeaderCurve = Parts.FieldsLeaderCurve
renderFieldsLeaderCurve :: Span.RenderedStrings -> WipFieldsLeaderCurve -> Parts.FieldsLeaderCurve
renderFieldsLeaderCurve _ value = value

type WipFieldsLeaderDirectedCallout = Parts.FieldsLeaderDirectedCallout
renderFieldsLeaderDirectedCallout :: Span.RenderedStrings -> WipFieldsLeaderDirectedCallout -> Parts.FieldsLeaderDirectedCallout
renderFieldsLeaderDirectedCallout _ value = value

type WipFieldsLeaderDirectedDimension = Parts.FieldsLeaderDirectedDimension
renderFieldsLeaderDirectedDimension :: Span.RenderedStrings -> WipFieldsLeaderDirectedDimension -> Parts.FieldsLeaderDirectedDimension
renderFieldsLeaderDirectedDimension _ value = value

type WipFieldsLeaderTerminator = Parts.FieldsLeaderTerminator
renderFieldsLeaderTerminator :: Span.RenderedStrings -> WipFieldsLeaderTerminator -> Parts.FieldsLeaderTerminator
renderFieldsLeaderTerminator _ value = value

type WipFieldsLengthFunction = Parts.FieldsLengthFunction
renderFieldsLengthFunction :: Span.RenderedStrings -> WipFieldsLengthFunction -> Parts.FieldsLengthFunction
renderFieldsLengthFunction _ value = value

type WipFieldsLengthMeasureWithUnit = Parts.FieldsLengthMeasureWithUnit
renderFieldsLengthMeasureWithUnit :: Span.RenderedStrings -> WipFieldsLengthMeasureWithUnit -> Parts.FieldsLengthMeasureWithUnit
renderFieldsLengthMeasureWithUnit _ value = value

type WipFieldsLengthUnit = Parts.FieldsLengthUnit
renderFieldsLengthUnit :: Span.RenderedStrings -> WipFieldsLengthUnit -> Parts.FieldsLengthUnit
renderFieldsLengthUnit _ value = value

type WipFieldsLightSource = Parts.FieldsLightSource
renderFieldsLightSource :: Span.RenderedStrings -> WipFieldsLightSource -> Parts.FieldsLightSource
renderFieldsLightSource _ value = value

type WipFieldsLightSourceAmbient = Parts.FieldsLightSourceAmbient
renderFieldsLightSourceAmbient :: Span.RenderedStrings -> WipFieldsLightSourceAmbient -> Parts.FieldsLightSourceAmbient
renderFieldsLightSourceAmbient _ value = value

type WipFieldsLightSourceDirectional = Parts.FieldsLightSourceDirectional
renderFieldsLightSourceDirectional :: Span.RenderedStrings -> WipFieldsLightSourceDirectional -> Parts.FieldsLightSourceDirectional
renderFieldsLightSourceDirectional _ value = value

type WipFieldsLightSourcePositional = Parts.FieldsLightSourcePositional
renderFieldsLightSourcePositional :: Span.RenderedStrings -> WipFieldsLightSourcePositional -> Parts.FieldsLightSourcePositional
renderFieldsLightSourcePositional _ value = value

type WipFieldsLightSourceSpot = Parts.FieldsLightSourceSpot
renderFieldsLightSourceSpot :: Span.RenderedStrings -> WipFieldsLightSourceSpot -> Parts.FieldsLightSourceSpot
renderFieldsLightSourceSpot _ value = value

type WipFieldsLikeExpression = Parts.FieldsLikeExpression
renderFieldsLikeExpression :: Span.RenderedStrings -> WipFieldsLikeExpression -> Parts.FieldsLikeExpression
renderFieldsLikeExpression _ value = value

data WipFieldsLimitsAndFits
  = WipFieldsLimitsAndFits
      { formVariance :: !(WipLabel)
      , zoneVariance :: !(WipLabel)
      , grade :: !(WipLabel)
      , source :: !(WipText)
      }

renderFieldsLimitsAndFits :: Span.RenderedStrings -> WipFieldsLimitsAndFits -> Parts.FieldsLimitsAndFits
renderFieldsLimitsAndFits strings (WipFieldsLimitsAndFits field_formVariance field_zoneVariance field_grade field_source) =
  Parts.FieldsLimitsAndFits (renderLabel strings field_formVariance) (renderLabel strings field_zoneVariance) (renderLabel strings field_grade) (renderText strings field_source)

type WipFieldsLine = Parts.FieldsLine
renderFieldsLine :: Span.RenderedStrings -> WipFieldsLine -> Parts.FieldsLine
renderFieldsLine _ value = value

type WipFieldsLineProfileTolerance = Parts.FieldsLineProfileTolerance
renderFieldsLineProfileTolerance :: Span.RenderedStrings -> WipFieldsLineProfileTolerance -> Parts.FieldsLineProfileTolerance
renderFieldsLineProfileTolerance _ value = value

type WipFieldsLinearDimension = Parts.FieldsLinearDimension
renderFieldsLinearDimension :: Span.RenderedStrings -> WipFieldsLinearDimension -> Parts.FieldsLinearDimension
renderFieldsLinearDimension _ value = value

type WipFieldsLiteralNumber = Parts.FieldsLiteralNumber
renderFieldsLiteralNumber :: Span.RenderedStrings -> WipFieldsLiteralNumber -> Parts.FieldsLiteralNumber
renderFieldsLiteralNumber _ value = value

type WipFieldsLocalTime = Parts.FieldsLocalTime
renderFieldsLocalTime :: Span.RenderedStrings -> WipFieldsLocalTime -> Parts.FieldsLocalTime
renderFieldsLocalTime _ value = value

type WipFieldsLocationShapeRepresentation = Parts.FieldsLocationShapeRepresentation
renderFieldsLocationShapeRepresentation :: Span.RenderedStrings -> WipFieldsLocationShapeRepresentation -> Parts.FieldsLocationShapeRepresentation
renderFieldsLocationShapeRepresentation _ value = value

type WipFieldsLocator = Parts.FieldsLocator
renderFieldsLocator :: Span.RenderedStrings -> WipFieldsLocator -> Parts.FieldsLocator
renderFieldsLocator _ value = value

type WipFieldsLog10Function = Parts.FieldsLog10Function
renderFieldsLog10Function :: Span.RenderedStrings -> WipFieldsLog10Function -> Parts.FieldsLog10Function
renderFieldsLog10Function _ value = value

type WipFieldsLog2Function = Parts.FieldsLog2Function
renderFieldsLog2Function :: Span.RenderedStrings -> WipFieldsLog2Function -> Parts.FieldsLog2Function
renderFieldsLog2Function _ value = value

type WipFieldsLogFunction = Parts.FieldsLogFunction
renderFieldsLogFunction :: Span.RenderedStrings -> WipFieldsLogFunction -> Parts.FieldsLogFunction
renderFieldsLogFunction _ value = value

type WipFieldsLoop = Parts.FieldsLoop
renderFieldsLoop :: Span.RenderedStrings -> WipFieldsLoop -> Parts.FieldsLoop
renderFieldsLoop _ value = value

data WipFieldsLotEffectivity
  = WipFieldsLotEffectivity
      { effectivityLotId :: !(WipIdentifier)
      , effectivityLotSize :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderFieldsLotEffectivity :: Span.RenderedStrings -> WipFieldsLotEffectivity -> Parts.FieldsLotEffectivity
renderFieldsLotEffectivity strings (WipFieldsLotEffectivity field_effectivityLotId field_effectivityLotSize) =
  Parts.FieldsLotEffectivity (renderIdentifier strings field_effectivityLotId) (field_effectivityLotSize)

type WipFieldsLuminousIntensityMeasureWithUnit = Parts.FieldsLuminousIntensityMeasureWithUnit
renderFieldsLuminousIntensityMeasureWithUnit :: Span.RenderedStrings -> WipFieldsLuminousIntensityMeasureWithUnit -> Parts.FieldsLuminousIntensityMeasureWithUnit
renderFieldsLuminousIntensityMeasureWithUnit _ value = value

type WipFieldsLuminousIntensityUnit = Parts.FieldsLuminousIntensityUnit
renderFieldsLuminousIntensityUnit :: Span.RenderedStrings -> WipFieldsLuminousIntensityUnit -> Parts.FieldsLuminousIntensityUnit
renderFieldsLuminousIntensityUnit _ value = value

data WipFieldsMakeFromUsageOption
  = WipFieldsMakeFromUsageOption
      { ranking :: !(I.Int64)
      , rankingRationale :: !(WipText)
      , quantity :: !(M.Ref (Domain.MeasureWithUnit))
      }

renderFieldsMakeFromUsageOption :: Span.RenderedStrings -> WipFieldsMakeFromUsageOption -> Parts.FieldsMakeFromUsageOption
renderFieldsMakeFromUsageOption strings (WipFieldsMakeFromUsageOption field_ranking field_rankingRationale field_quantity) =
  Parts.FieldsMakeFromUsageOption (field_ranking) (renderText strings field_rankingRationale) (field_quantity)

type WipFieldsManifoldSolidBrep = Parts.FieldsManifoldSolidBrep
renderFieldsManifoldSolidBrep :: Span.RenderedStrings -> WipFieldsManifoldSolidBrep -> Parts.FieldsManifoldSolidBrep
renderFieldsManifoldSolidBrep _ value = value

type WipFieldsManifoldSubsurfaceShapeRepresentation = Parts.FieldsManifoldSubsurfaceShapeRepresentation
renderFieldsManifoldSubsurfaceShapeRepresentation :: Span.RenderedStrings -> WipFieldsManifoldSubsurfaceShapeRepresentation -> Parts.FieldsManifoldSubsurfaceShapeRepresentation
renderFieldsManifoldSubsurfaceShapeRepresentation _ value = value

type WipFieldsManifoldSurfaceShapeRepresentation = Parts.FieldsManifoldSurfaceShapeRepresentation
renderFieldsManifoldSurfaceShapeRepresentation :: Span.RenderedStrings -> WipFieldsManifoldSurfaceShapeRepresentation -> Parts.FieldsManifoldSurfaceShapeRepresentation
renderFieldsManifoldSurfaceShapeRepresentation _ value = value

type WipFieldsMappedItem = Parts.FieldsMappedItem
renderFieldsMappedItem :: Span.RenderedStrings -> WipFieldsMappedItem -> Parts.FieldsMappedItem
renderFieldsMappedItem _ value = value

type WipFieldsMassMeasureWithUnit = Parts.FieldsMassMeasureWithUnit
renderFieldsMassMeasureWithUnit :: Span.RenderedStrings -> WipFieldsMassMeasureWithUnit -> Parts.FieldsMassMeasureWithUnit
renderFieldsMassMeasureWithUnit _ value = value

type WipFieldsMassUnit = Parts.FieldsMassUnit
renderFieldsMassUnit :: Span.RenderedStrings -> WipFieldsMassUnit -> Parts.FieldsMassUnit
renderFieldsMassUnit _ value = value

data WipFieldsMaterialDesignation
  = WipFieldsMaterialDesignation
      { name :: !(WipLabel)
      , definitions :: !(S.SmallArray (Domain.CharacterizedDefinition))
      }

renderFieldsMaterialDesignation :: Span.RenderedStrings -> WipFieldsMaterialDesignation -> Parts.FieldsMaterialDesignation
renderFieldsMaterialDesignation strings (WipFieldsMaterialDesignation field_name field_definitions) =
  Parts.FieldsMaterialDesignation (renderLabel strings field_name) (field_definitions)

data WipFieldsMaterialDesignationCharacterization
  = WipFieldsMaterialDesignationCharacterization
      { name :: !(WipLabel)
      , description :: !(WipText)
      , designation :: !(M.Ref (Domain.MaterialDesignation))
      , property :: !(Domain.CharacterizedMaterialProperty)
      }

renderFieldsMaterialDesignationCharacterization :: Span.RenderedStrings -> WipFieldsMaterialDesignationCharacterization -> Parts.FieldsMaterialDesignationCharacterization
renderFieldsMaterialDesignationCharacterization strings (WipFieldsMaterialDesignationCharacterization field_name field_description field_designation field_property) =
  Parts.FieldsMaterialDesignationCharacterization (renderLabel strings field_name) (renderText strings field_description) (field_designation) (field_property)

type WipFieldsMaterialProperty = Parts.FieldsMaterialProperty
renderFieldsMaterialProperty :: Span.RenderedStrings -> WipFieldsMaterialProperty -> Parts.FieldsMaterialProperty
renderFieldsMaterialProperty _ value = value

type WipFieldsMaterialPropertyRepresentation = Parts.FieldsMaterialPropertyRepresentation
renderFieldsMaterialPropertyRepresentation :: Span.RenderedStrings -> WipFieldsMaterialPropertyRepresentation -> Parts.FieldsMaterialPropertyRepresentation
renderFieldsMaterialPropertyRepresentation _ value = value

type WipFieldsMaximumFunction = Parts.FieldsMaximumFunction
renderFieldsMaximumFunction :: Span.RenderedStrings -> WipFieldsMaximumFunction -> Parts.FieldsMaximumFunction
renderFieldsMaximumFunction _ value = value

data WipFieldsMeasureQualification
  = WipFieldsMeasureQualification
      { name :: !(WipLabel)
      , description :: !(WipText)
      , qualifiedMeasure :: !(M.Ref (Domain.MeasureWithUnit))
      , qualifiers :: !(S.SmallArray (Domain.ValueQualifier))
      }

renderFieldsMeasureQualification :: Span.RenderedStrings -> WipFieldsMeasureQualification -> Parts.FieldsMeasureQualification
renderFieldsMeasureQualification strings (WipFieldsMeasureQualification field_name field_description field_qualifiedMeasure field_qualifiers) =
  Parts.FieldsMeasureQualification (renderLabel strings field_name) (renderText strings field_description) (field_qualifiedMeasure) (field_qualifiers)

type WipFieldsMeasureRepresentationItem = Parts.FieldsMeasureRepresentationItem
renderFieldsMeasureRepresentationItem :: Span.RenderedStrings -> WipFieldsMeasureRepresentationItem -> Parts.FieldsMeasureRepresentationItem
renderFieldsMeasureRepresentationItem _ value = value

data WipFieldsMeasureWithUnit
  = WipFieldsMeasureWithUnit
      { valueComponent :: !(WipMeasureValue)
      , unitComponent :: !(Domain.Unit)
      }

renderFieldsMeasureWithUnit :: Span.RenderedStrings -> WipFieldsMeasureWithUnit -> Parts.FieldsMeasureWithUnit
renderFieldsMeasureWithUnit strings (WipFieldsMeasureWithUnit field_valueComponent field_unitComponent) =
  Parts.FieldsMeasureWithUnit (renderMeasureValue strings field_valueComponent) (field_unitComponent)

type WipFieldsMechanicalDesignGeometricPresentationArea = Parts.FieldsMechanicalDesignGeometricPresentationArea
renderFieldsMechanicalDesignGeometricPresentationArea :: Span.RenderedStrings -> WipFieldsMechanicalDesignGeometricPresentationArea -> Parts.FieldsMechanicalDesignGeometricPresentationArea
renderFieldsMechanicalDesignGeometricPresentationArea _ value = value

type WipFieldsMechanicalDesignGeometricPresentationRepresentation = Parts.FieldsMechanicalDesignGeometricPresentationRepresentation
renderFieldsMechanicalDesignGeometricPresentationRepresentation :: Span.RenderedStrings -> WipFieldsMechanicalDesignGeometricPresentationRepresentation -> Parts.FieldsMechanicalDesignGeometricPresentationRepresentation
renderFieldsMechanicalDesignGeometricPresentationRepresentation _ value = value

type WipFieldsMechanism = Parts.FieldsMechanism
renderFieldsMechanism :: Span.RenderedStrings -> WipFieldsMechanism -> Parts.FieldsMechanism
renderFieldsMechanism _ value = value

type WipFieldsMechanismBasePlacement = Parts.FieldsMechanismBasePlacement
renderFieldsMechanismBasePlacement :: Span.RenderedStrings -> WipFieldsMechanismBasePlacement -> Parts.FieldsMechanismBasePlacement
renderFieldsMechanismBasePlacement _ value = value

type WipFieldsMinimumFunction = Parts.FieldsMinimumFunction
renderFieldsMinimumFunction :: Span.RenderedStrings -> WipFieldsMinimumFunction -> Parts.FieldsMinimumFunction
renderFieldsMinimumFunction _ value = value

type WipFieldsMinusExpression = Parts.FieldsMinusExpression
renderFieldsMinusExpression :: Span.RenderedStrings -> WipFieldsMinusExpression -> Parts.FieldsMinusExpression
renderFieldsMinusExpression _ value = value

type WipFieldsMinusFunction = Parts.FieldsMinusFunction
renderFieldsMinusFunction :: Span.RenderedStrings -> WipFieldsMinusFunction -> Parts.FieldsMinusFunction
renderFieldsMinusFunction _ value = value

type WipFieldsModExpression = Parts.FieldsModExpression
renderFieldsModExpression :: Span.RenderedStrings -> WipFieldsModExpression -> Parts.FieldsModExpression
renderFieldsModExpression _ value = value

type WipFieldsModifiedGeometricTolerance = Parts.FieldsModifiedGeometricTolerance
renderFieldsModifiedGeometricTolerance :: Span.RenderedStrings -> WipFieldsModifiedGeometricTolerance -> Parts.FieldsModifiedGeometricTolerance
renderFieldsModifiedGeometricTolerance _ value = value

type WipFieldsModifiedPattern = Parts.FieldsModifiedPattern
renderFieldsModifiedPattern :: Span.RenderedStrings -> WipFieldsModifiedPattern -> Parts.FieldsModifiedPattern
renderFieldsModifiedPattern _ value = value

type WipFieldsMomentsOfInertiaRepresentation = Parts.FieldsMomentsOfInertiaRepresentation
renderFieldsMomentsOfInertiaRepresentation :: Span.RenderedStrings -> WipFieldsMomentsOfInertiaRepresentation -> Parts.FieldsMomentsOfInertiaRepresentation
renderFieldsMomentsOfInertiaRepresentation _ value = value

type WipFieldsMotionLinkRelationship = Parts.FieldsMotionLinkRelationship
renderFieldsMotionLinkRelationship :: Span.RenderedStrings -> WipFieldsMotionLinkRelationship -> Parts.FieldsMotionLinkRelationship
renderFieldsMotionLinkRelationship _ value = value

type WipFieldsMultExpression = Parts.FieldsMultExpression
renderFieldsMultExpression :: Span.RenderedStrings -> WipFieldsMultExpression -> Parts.FieldsMultExpression
renderFieldsMultExpression _ value = value

type WipFieldsMultiLanguageAttributeAssignment = Parts.FieldsMultiLanguageAttributeAssignment
renderFieldsMultiLanguageAttributeAssignment :: Span.RenderedStrings -> WipFieldsMultiLanguageAttributeAssignment -> Parts.FieldsMultiLanguageAttributeAssignment
renderFieldsMultiLanguageAttributeAssignment _ value = value

type WipFieldsMultipleArityBooleanExpression = Parts.FieldsMultipleArityBooleanExpression
renderFieldsMultipleArityBooleanExpression :: Span.RenderedStrings -> WipFieldsMultipleArityBooleanExpression -> Parts.FieldsMultipleArityBooleanExpression
renderFieldsMultipleArityBooleanExpression _ value = value

type WipFieldsMultipleArityFunctionCall = Parts.FieldsMultipleArityFunctionCall
renderFieldsMultipleArityFunctionCall :: Span.RenderedStrings -> WipFieldsMultipleArityFunctionCall -> Parts.FieldsMultipleArityFunctionCall
renderFieldsMultipleArityFunctionCall _ value = value

type WipFieldsMultipleArityGenericExpression = Parts.FieldsMultipleArityGenericExpression
renderFieldsMultipleArityGenericExpression :: Span.RenderedStrings -> WipFieldsMultipleArityGenericExpression -> Parts.FieldsMultipleArityGenericExpression
renderFieldsMultipleArityGenericExpression _ value = value

type WipFieldsMultipleArityNumericExpression = Parts.FieldsMultipleArityNumericExpression
renderFieldsMultipleArityNumericExpression :: Span.RenderedStrings -> WipFieldsMultipleArityNumericExpression -> Parts.FieldsMultipleArityNumericExpression
renderFieldsMultipleArityNumericExpression _ value = value

data WipFieldsNameAssignment
  = WipFieldsNameAssignment
      { assignedName :: !(WipLabel)
      }

renderFieldsNameAssignment :: Span.RenderedStrings -> WipFieldsNameAssignment -> Parts.FieldsNameAssignment
renderFieldsNameAssignment strings (WipFieldsNameAssignment field_assignedName) =
  Parts.FieldsNameAssignment (renderLabel strings field_assignedName)

data WipFieldsNameAttribute
  = WipFieldsNameAttribute
      { attributeValue :: !(WipLabel)
      , namedItem :: !(Domain.NameAttributeSelect)
      }

renderFieldsNameAttribute :: Span.RenderedStrings -> WipFieldsNameAttribute -> Parts.FieldsNameAttribute
renderFieldsNameAttribute strings (WipFieldsNameAttribute field_attributeValue field_namedItem) =
  Parts.FieldsNameAttribute (renderLabel strings field_attributeValue) (field_namedItem)

type WipFieldsNamedUnit = Parts.FieldsNamedUnit
renderFieldsNamedUnit :: Span.RenderedStrings -> WipFieldsNamedUnit -> Parts.FieldsNamedUnit
renderFieldsNamedUnit _ value = value

type WipFieldsNamedUnitVariable = Parts.FieldsNamedUnitVariable
renderFieldsNamedUnitVariable :: Span.RenderedStrings -> WipFieldsNamedUnitVariable -> Parts.FieldsNamedUnitVariable
renderFieldsNamedUnitVariable _ value = value

type WipFieldsNextAssemblyUsageOccurrence = Parts.FieldsNextAssemblyUsageOccurrence
renderFieldsNextAssemblyUsageOccurrence :: Span.RenderedStrings -> WipFieldsNextAssemblyUsageOccurrence -> Parts.FieldsNextAssemblyUsageOccurrence
renderFieldsNextAssemblyUsageOccurrence _ value = value

type WipFieldsNgonClosedProfile = Parts.FieldsNgonClosedProfile
renderFieldsNgonClosedProfile :: Span.RenderedStrings -> WipFieldsNgonClosedProfile -> Parts.FieldsNgonClosedProfile
renderFieldsNgonClosedProfile _ value = value

type WipFieldsNonManifoldSurfaceShapeRepresentation = Parts.FieldsNonManifoldSurfaceShapeRepresentation
renderFieldsNonManifoldSurfaceShapeRepresentation :: Span.RenderedStrings -> WipFieldsNonManifoldSurfaceShapeRepresentation -> Parts.FieldsNonManifoldSurfaceShapeRepresentation
renderFieldsNonManifoldSurfaceShapeRepresentation _ value = value

type WipFieldsNotExpression = Parts.FieldsNotExpression
renderFieldsNotExpression :: Span.RenderedStrings -> WipFieldsNotExpression -> Parts.FieldsNotExpression
renderFieldsNotExpression _ value = value

type WipFieldsNumericDefinedFunction = Parts.FieldsNumericDefinedFunction
renderFieldsNumericDefinedFunction :: Span.RenderedStrings -> WipFieldsNumericDefinedFunction -> Parts.FieldsNumericDefinedFunction
renderFieldsNumericDefinedFunction _ value = value

type WipFieldsNumericExpression = Parts.FieldsNumericExpression
renderFieldsNumericExpression :: Span.RenderedStrings -> WipFieldsNumericExpression -> Parts.FieldsNumericExpression
renderFieldsNumericExpression _ value = value

type WipFieldsNumericVariable = Parts.FieldsNumericVariable
renderFieldsNumericVariable :: Span.RenderedStrings -> WipFieldsNumericVariable -> Parts.FieldsNumericVariable
renderFieldsNumericVariable _ value = value

data WipFieldsObjectRole
  = WipFieldsObjectRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsObjectRole :: Span.RenderedStrings -> WipFieldsObjectRole -> Parts.FieldsObjectRole
renderFieldsObjectRole strings (WipFieldsObjectRole field_name field_description) =
  Parts.FieldsObjectRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsOddFunction = Parts.FieldsOddFunction
renderFieldsOddFunction :: Span.RenderedStrings -> WipFieldsOddFunction -> Parts.FieldsOddFunction
renderFieldsOddFunction _ value = value

type WipFieldsOffsetCurve2D = Parts.FieldsOffsetCurve2D
renderFieldsOffsetCurve2D :: Span.RenderedStrings -> WipFieldsOffsetCurve2D -> Parts.FieldsOffsetCurve2D
renderFieldsOffsetCurve2D _ value = value

type WipFieldsOffsetCurve3D = Parts.FieldsOffsetCurve3D
renderFieldsOffsetCurve3D :: Span.RenderedStrings -> WipFieldsOffsetCurve3D -> Parts.FieldsOffsetCurve3D
renderFieldsOffsetCurve3D _ value = value

type WipFieldsOffsetSurface = Parts.FieldsOffsetSurface
renderFieldsOffsetSurface :: Span.RenderedStrings -> WipFieldsOffsetSurface -> Parts.FieldsOffsetSurface
renderFieldsOffsetSurface _ value = value

type WipFieldsOneDirectionRepeatFactor = Parts.FieldsOneDirectionRepeatFactor
renderFieldsOneDirectionRepeatFactor :: Span.RenderedStrings -> WipFieldsOneDirectionRepeatFactor -> Parts.FieldsOneDirectionRepeatFactor
renderFieldsOneDirectionRepeatFactor _ value = value

type WipFieldsOpenPathProfile = Parts.FieldsOpenPathProfile
renderFieldsOpenPathProfile :: Span.RenderedStrings -> WipFieldsOpenPathProfile -> Parts.FieldsOpenPathProfile
renderFieldsOpenPathProfile _ value = value

type WipFieldsOpenShell = Parts.FieldsOpenShell
renderFieldsOpenShell :: Span.RenderedStrings -> WipFieldsOpenShell -> Parts.FieldsOpenShell
renderFieldsOpenShell _ value = value

type WipFieldsOrExpression = Parts.FieldsOrExpression
renderFieldsOrExpression :: Span.RenderedStrings -> WipFieldsOrExpression -> Parts.FieldsOrExpression
renderFieldsOrExpression _ value = value

type WipFieldsOrdinateDimension = Parts.FieldsOrdinateDimension
renderFieldsOrdinateDimension :: Span.RenderedStrings -> WipFieldsOrdinateDimension -> Parts.FieldsOrdinateDimension
renderFieldsOrdinateDimension _ value = value

data WipFieldsOrganization
  = WipFieldsOrganization
      { id :: !(P.Maybe (WipIdentifier))
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsOrganization :: Span.RenderedStrings -> WipFieldsOrganization -> Parts.FieldsOrganization
renderFieldsOrganization strings (WipFieldsOrganization field_id field_name field_description) =
  Parts.FieldsOrganization (case field_id of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) }) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsOrganizationAssignment = Parts.FieldsOrganizationAssignment
renderFieldsOrganizationAssignment :: Span.RenderedStrings -> WipFieldsOrganizationAssignment -> Parts.FieldsOrganizationAssignment
renderFieldsOrganizationAssignment _ value = value

data WipFieldsOrganizationRelationship
  = WipFieldsOrganizationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingOrganization :: !(M.Ref (Domain.Organization))
      , relatedOrganization :: !(M.Ref (Domain.Organization))
      }

renderFieldsOrganizationRelationship :: Span.RenderedStrings -> WipFieldsOrganizationRelationship -> Parts.FieldsOrganizationRelationship
renderFieldsOrganizationRelationship strings (WipFieldsOrganizationRelationship field_name field_description field_relatingOrganization field_relatedOrganization) =
  Parts.FieldsOrganizationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingOrganization) (field_relatedOrganization)

data WipFieldsOrganizationRole
  = WipFieldsOrganizationRole
      { name :: !(WipLabel)
      }

renderFieldsOrganizationRole :: Span.RenderedStrings -> WipFieldsOrganizationRole -> Parts.FieldsOrganizationRole
renderFieldsOrganizationRole strings (WipFieldsOrganizationRole field_name) =
  Parts.FieldsOrganizationRole (renderLabel strings field_name)

data WipFieldsOrganizationalAddress
  = WipFieldsOrganizationalAddress
      { organizations :: !(A.PrimArray (M.Ref (Domain.Organization)))
      , description :: !(P.Maybe (WipText))
      }

renderFieldsOrganizationalAddress :: Span.RenderedStrings -> WipFieldsOrganizationalAddress -> Parts.FieldsOrganizationalAddress
renderFieldsOrganizationalAddress strings (WipFieldsOrganizationalAddress field_organizations field_description) =
  Parts.FieldsOrganizationalAddress (field_organizations) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsOrganizationalProject
  = WipFieldsOrganizationalProject
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , responsibleOrganizations :: !(A.PrimArray (M.Ref (Domain.Organization)))
      }

renderFieldsOrganizationalProject :: Span.RenderedStrings -> WipFieldsOrganizationalProject -> Parts.FieldsOrganizationalProject
renderFieldsOrganizationalProject strings (WipFieldsOrganizationalProject field_name field_description field_responsibleOrganizations) =
  Parts.FieldsOrganizationalProject (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_responsibleOrganizations)

type WipFieldsOrganizationalProjectAssignment = Parts.FieldsOrganizationalProjectAssignment
renderFieldsOrganizationalProjectAssignment :: Span.RenderedStrings -> WipFieldsOrganizationalProjectAssignment -> Parts.FieldsOrganizationalProjectAssignment
renderFieldsOrganizationalProjectAssignment _ value = value

data WipFieldsOrganizationalProjectRelationship
  = WipFieldsOrganizationalProjectRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingOrganizationalProject :: !(M.Ref (Domain.OrganizationalProject))
      , relatedOrganizationalProject :: !(M.Ref (Domain.OrganizationalProject))
      }

renderFieldsOrganizationalProjectRelationship :: Span.RenderedStrings -> WipFieldsOrganizationalProjectRelationship -> Parts.FieldsOrganizationalProjectRelationship
renderFieldsOrganizationalProjectRelationship strings (WipFieldsOrganizationalProjectRelationship field_name field_description field_relatingOrganizationalProject field_relatedOrganizationalProject) =
  Parts.FieldsOrganizationalProjectRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingOrganizationalProject) (field_relatedOrganizationalProject)

data WipFieldsOrganizationalProjectRole
  = WipFieldsOrganizationalProjectRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsOrganizationalProjectRole :: Span.RenderedStrings -> WipFieldsOrganizationalProjectRole -> Parts.FieldsOrganizationalProjectRole
renderFieldsOrganizationalProjectRole strings (WipFieldsOrganizationalProjectRole field_name field_description) =
  Parts.FieldsOrganizationalProjectRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsOrientedClosedShell = Parts.FieldsOrientedClosedShell
renderFieldsOrientedClosedShell :: Span.RenderedStrings -> WipFieldsOrientedClosedShell -> Parts.FieldsOrientedClosedShell
renderFieldsOrientedClosedShell _ value = value

type WipFieldsOrientedEdge = Parts.FieldsOrientedEdge
renderFieldsOrientedEdge :: Span.RenderedStrings -> WipFieldsOrientedEdge -> Parts.FieldsOrientedEdge
renderFieldsOrientedEdge _ value = value

type WipFieldsOrientedFace = Parts.FieldsOrientedFace
renderFieldsOrientedFace :: Span.RenderedStrings -> WipFieldsOrientedFace -> Parts.FieldsOrientedFace
renderFieldsOrientedFace _ value = value

type WipFieldsOrientedOpenShell = Parts.FieldsOrientedOpenShell
renderFieldsOrientedOpenShell :: Span.RenderedStrings -> WipFieldsOrientedOpenShell -> Parts.FieldsOrientedOpenShell
renderFieldsOrientedOpenShell _ value = value

type WipFieldsOrientedPath = Parts.FieldsOrientedPath
renderFieldsOrientedPath :: Span.RenderedStrings -> WipFieldsOrientedPath -> Parts.FieldsOrientedPath
renderFieldsOrientedPath _ value = value

type WipFieldsOrientedSurface = Parts.FieldsOrientedSurface
renderFieldsOrientedSurface :: Span.RenderedStrings -> WipFieldsOrientedSurface -> Parts.FieldsOrientedSurface
renderFieldsOrientedSurface _ value = value

type WipFieldsOuterBoundaryCurve = Parts.FieldsOuterBoundaryCurve
renderFieldsOuterBoundaryCurve :: Span.RenderedStrings -> WipFieldsOuterBoundaryCurve -> Parts.FieldsOuterBoundaryCurve
renderFieldsOuterBoundaryCurve _ value = value

type WipFieldsOverRidingStyledItem = Parts.FieldsOverRidingStyledItem
renderFieldsOverRidingStyledItem :: Span.RenderedStrings -> WipFieldsOverRidingStyledItem -> Parts.FieldsOverRidingStyledItem
renderFieldsOverRidingStyledItem _ value = value

type WipFieldsPackageProductConceptFeature = Parts.FieldsPackageProductConceptFeature
renderFieldsPackageProductConceptFeature :: Span.RenderedStrings -> WipFieldsPackageProductConceptFeature -> Parts.FieldsPackageProductConceptFeature
renderFieldsPackageProductConceptFeature _ value = value

data WipFieldsPairActuator
  = WipFieldsPairActuator
      { actuatedPair :: !(M.Ref (Domain.KinematicPair))
      , name :: !(WipLabel)
      }

renderFieldsPairActuator :: Span.RenderedStrings -> WipFieldsPairActuator -> Parts.FieldsPairActuator
renderFieldsPairActuator strings (WipFieldsPairActuator field_actuatedPair field_name) =
  Parts.FieldsPairActuator (field_actuatedPair) (renderLabel strings field_name)

type WipFieldsPairValue = Parts.FieldsPairValue
renderFieldsPairValue :: Span.RenderedStrings -> WipFieldsPairValue -> Parts.FieldsPairValue
renderFieldsPairValue _ value = value

type WipFieldsParabola = Parts.FieldsParabola
renderFieldsParabola :: Span.RenderedStrings -> WipFieldsParabola -> Parts.FieldsParabola
renderFieldsParabola _ value = value

type WipFieldsParallelOffset = Parts.FieldsParallelOffset
renderFieldsParallelOffset :: Span.RenderedStrings -> WipFieldsParallelOffset -> Parts.FieldsParallelOffset
renderFieldsParallelOffset _ value = value

type WipFieldsParallelismTolerance = Parts.FieldsParallelismTolerance
renderFieldsParallelismTolerance :: Span.RenderedStrings -> WipFieldsParallelismTolerance -> Parts.FieldsParallelismTolerance
renderFieldsParallelismTolerance _ value = value

type WipFieldsParametricRepresentationContext = Parts.FieldsParametricRepresentationContext
renderFieldsParametricRepresentationContext :: Span.RenderedStrings -> WipFieldsParametricRepresentationContext -> Parts.FieldsParametricRepresentationContext
renderFieldsParametricRepresentationContext _ value = value

type WipFieldsPartialCircularProfile = Parts.FieldsPartialCircularProfile
renderFieldsPartialCircularProfile :: Span.RenderedStrings -> WipFieldsPartialCircularProfile -> Parts.FieldsPartialCircularProfile
renderFieldsPartialCircularProfile _ value = value

type WipFieldsPath = Parts.FieldsPath
renderFieldsPath :: Span.RenderedStrings -> WipFieldsPath -> Parts.FieldsPath
renderFieldsPath _ value = value

type WipFieldsPathFeatureComponent = Parts.FieldsPathFeatureComponent
renderFieldsPathFeatureComponent :: Span.RenderedStrings -> WipFieldsPathFeatureComponent -> Parts.FieldsPathFeatureComponent
renderFieldsPathFeatureComponent _ value = value

type WipFieldsPathShapeRepresentation = Parts.FieldsPathShapeRepresentation
renderFieldsPathShapeRepresentation :: Span.RenderedStrings -> WipFieldsPathShapeRepresentation -> Parts.FieldsPathShapeRepresentation
renderFieldsPathShapeRepresentation _ value = value

type WipFieldsPatternOffsetMembership = Parts.FieldsPatternOffsetMembership
renderFieldsPatternOffsetMembership :: Span.RenderedStrings -> WipFieldsPatternOffsetMembership -> Parts.FieldsPatternOffsetMembership
renderFieldsPatternOffsetMembership _ value = value

type WipFieldsPatternOmitMembership = Parts.FieldsPatternOmitMembership
renderFieldsPatternOmitMembership :: Span.RenderedStrings -> WipFieldsPatternOmitMembership -> Parts.FieldsPatternOmitMembership
renderFieldsPatternOmitMembership _ value = value

type WipFieldsPcurve = Parts.FieldsPcurve
renderFieldsPcurve :: Span.RenderedStrings -> WipFieldsPcurve -> Parts.FieldsPcurve
renderFieldsPcurve _ value = value

type WipFieldsPerpendicularTo = Parts.FieldsPerpendicularTo
renderFieldsPerpendicularTo :: Span.RenderedStrings -> WipFieldsPerpendicularTo -> Parts.FieldsPerpendicularTo
renderFieldsPerpendicularTo _ value = value

type WipFieldsPerpendicularityTolerance = Parts.FieldsPerpendicularityTolerance
renderFieldsPerpendicularityTolerance :: Span.RenderedStrings -> WipFieldsPerpendicularityTolerance -> Parts.FieldsPerpendicularityTolerance
renderFieldsPerpendicularityTolerance _ value = value

data WipFieldsPerson
  = WipFieldsPerson
      { id :: !(WipIdentifier)
      , lastName :: !(P.Maybe (WipLabel))
      , firstName :: !(P.Maybe (WipLabel))
      , middleNames :: !(P.Maybe (S.SmallArray (WipLabel)))
      , prefixTitles :: !(P.Maybe (S.SmallArray (WipLabel)))
      , suffixTitles :: !(P.Maybe (S.SmallArray (WipLabel)))
      }

renderFieldsPerson :: Span.RenderedStrings -> WipFieldsPerson -> Parts.FieldsPerson
renderFieldsPerson strings (WipFieldsPerson field_id field_lastName field_firstName field_middleNames field_prefixTitles field_suffixTitles) =
  Parts.FieldsPerson (renderIdentifier strings field_id) (case field_lastName of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_firstName of { Nothing -> Nothing; Just present -> Just (renderLabel strings present) }) (case field_middleNames of { Nothing -> Nothing; Just present -> Just (renderArray1 strings present) }) (case field_prefixTitles of { Nothing -> Nothing; Just present -> Just (renderArray1 strings present) }) (case field_suffixTitles of { Nothing -> Nothing; Just present -> Just (renderArray1 strings present) })

type WipFieldsPersonAndOrganization = Parts.FieldsPersonAndOrganization
renderFieldsPersonAndOrganization :: Span.RenderedStrings -> WipFieldsPersonAndOrganization -> Parts.FieldsPersonAndOrganization
renderFieldsPersonAndOrganization _ value = value

type WipFieldsPersonAndOrganizationAddress = Parts.FieldsPersonAndOrganizationAddress
renderFieldsPersonAndOrganizationAddress :: Span.RenderedStrings -> WipFieldsPersonAndOrganizationAddress -> Parts.FieldsPersonAndOrganizationAddress
renderFieldsPersonAndOrganizationAddress _ value = value

type WipFieldsPersonAndOrganizationAssignment = Parts.FieldsPersonAndOrganizationAssignment
renderFieldsPersonAndOrganizationAssignment :: Span.RenderedStrings -> WipFieldsPersonAndOrganizationAssignment -> Parts.FieldsPersonAndOrganizationAssignment
renderFieldsPersonAndOrganizationAssignment _ value = value

data WipFieldsPersonAndOrganizationRole
  = WipFieldsPersonAndOrganizationRole
      { name :: !(WipLabel)
      }

renderFieldsPersonAndOrganizationRole :: Span.RenderedStrings -> WipFieldsPersonAndOrganizationRole -> Parts.FieldsPersonAndOrganizationRole
renderFieldsPersonAndOrganizationRole strings (WipFieldsPersonAndOrganizationRole field_name) =
  Parts.FieldsPersonAndOrganizationRole (renderLabel strings field_name)

data WipFieldsPersonalAddress
  = WipFieldsPersonalAddress
      { people :: !(A.PrimArray (M.Ref (Domain.Person)))
      , description :: !(P.Maybe (WipText))
      }

renderFieldsPersonalAddress :: Span.RenderedStrings -> WipFieldsPersonalAddress -> Parts.FieldsPersonalAddress
renderFieldsPersonalAddress strings (WipFieldsPersonalAddress field_people field_description) =
  Parts.FieldsPersonalAddress (field_people) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsPhysicallyModelledProductDefinition = Parts.FieldsPhysicallyModelledProductDefinition
renderFieldsPhysicallyModelledProductDefinition :: Span.RenderedStrings -> WipFieldsPhysicallyModelledProductDefinition -> Parts.FieldsPhysicallyModelledProductDefinition
renderFieldsPhysicallyModelledProductDefinition _ value = value

type WipFieldsPlacedDatumTargetFeature = Parts.FieldsPlacedDatumTargetFeature
renderFieldsPlacedDatumTargetFeature :: Span.RenderedStrings -> WipFieldsPlacedDatumTargetFeature -> Parts.FieldsPlacedDatumTargetFeature
renderFieldsPlacedDatumTargetFeature _ value = value

type WipFieldsPlacedFeature = Parts.FieldsPlacedFeature
renderFieldsPlacedFeature :: Span.RenderedStrings -> WipFieldsPlacedFeature -> Parts.FieldsPlacedFeature
renderFieldsPlacedFeature _ value = value

type WipFieldsPlacement = Parts.FieldsPlacement
renderFieldsPlacement :: Span.RenderedStrings -> WipFieldsPlacement -> Parts.FieldsPlacement
renderFieldsPlacement _ value = value

type WipFieldsPlanarBox = Parts.FieldsPlanarBox
renderFieldsPlanarBox :: Span.RenderedStrings -> WipFieldsPlanarBox -> Parts.FieldsPlanarBox
renderFieldsPlanarBox _ value = value

type WipFieldsPlanarCurvePair = Parts.FieldsPlanarCurvePair
renderFieldsPlanarCurvePair :: Span.RenderedStrings -> WipFieldsPlanarCurvePair -> Parts.FieldsPlanarCurvePair
renderFieldsPlanarCurvePair _ value = value

type WipFieldsPlanarCurvePairRange = Parts.FieldsPlanarCurvePairRange
renderFieldsPlanarCurvePairRange :: Span.RenderedStrings -> WipFieldsPlanarCurvePairRange -> Parts.FieldsPlanarCurvePairRange
renderFieldsPlanarCurvePairRange _ value = value

type WipFieldsPlanarExtent = Parts.FieldsPlanarExtent
renderFieldsPlanarExtent :: Span.RenderedStrings -> WipFieldsPlanarExtent -> Parts.FieldsPlanarExtent
renderFieldsPlanarExtent _ value = value

type WipFieldsPlanarPair = Parts.FieldsPlanarPair
renderFieldsPlanarPair :: Span.RenderedStrings -> WipFieldsPlanarPair -> Parts.FieldsPlanarPair
renderFieldsPlanarPair _ value = value

type WipFieldsPlanarPairRange = Parts.FieldsPlanarPairRange
renderFieldsPlanarPairRange :: Span.RenderedStrings -> WipFieldsPlanarPairRange -> Parts.FieldsPlanarPairRange
renderFieldsPlanarPairRange _ value = value

type WipFieldsPlanarPairValue = Parts.FieldsPlanarPairValue
renderFieldsPlanarPairValue :: Span.RenderedStrings -> WipFieldsPlanarPairValue -> Parts.FieldsPlanarPairValue
renderFieldsPlanarPairValue _ value = value

type WipFieldsPlanarShapeRepresentation = Parts.FieldsPlanarShapeRepresentation
renderFieldsPlanarShapeRepresentation :: Span.RenderedStrings -> WipFieldsPlanarShapeRepresentation -> Parts.FieldsPlanarShapeRepresentation
renderFieldsPlanarShapeRepresentation _ value = value

type WipFieldsPlane = Parts.FieldsPlane
renderFieldsPlane :: Span.RenderedStrings -> WipFieldsPlane -> Parts.FieldsPlane
renderFieldsPlane _ value = value

type WipFieldsPlaneAngleMeasureWithUnit = Parts.FieldsPlaneAngleMeasureWithUnit
renderFieldsPlaneAngleMeasureWithUnit :: Span.RenderedStrings -> WipFieldsPlaneAngleMeasureWithUnit -> Parts.FieldsPlaneAngleMeasureWithUnit
renderFieldsPlaneAngleMeasureWithUnit _ value = value

type WipFieldsPlaneAngleUnit = Parts.FieldsPlaneAngleUnit
renderFieldsPlaneAngleUnit :: Span.RenderedStrings -> WipFieldsPlaneAngleUnit -> Parts.FieldsPlaneAngleUnit
renderFieldsPlaneAngleUnit _ value = value

type WipFieldsPlusExpression = Parts.FieldsPlusExpression
renderFieldsPlusExpression :: Span.RenderedStrings -> WipFieldsPlusExpression -> Parts.FieldsPlusExpression
renderFieldsPlusExpression _ value = value

type WipFieldsPlusMinusTolerance = Parts.FieldsPlusMinusTolerance
renderFieldsPlusMinusTolerance :: Span.RenderedStrings -> WipFieldsPlusMinusTolerance -> Parts.FieldsPlusMinusTolerance
renderFieldsPlusMinusTolerance _ value = value

type WipFieldsPocket = Parts.FieldsPocket
renderFieldsPocket :: Span.RenderedStrings -> WipFieldsPocket -> Parts.FieldsPocket
renderFieldsPocket _ value = value

type WipFieldsPocketBottom = Parts.FieldsPocketBottom
renderFieldsPocketBottom :: Span.RenderedStrings -> WipFieldsPocketBottom -> Parts.FieldsPocketBottom
renderFieldsPocketBottom _ value = value

type WipFieldsPoint = Parts.FieldsPoint
renderFieldsPoint :: Span.RenderedStrings -> WipFieldsPoint -> Parts.FieldsPoint
renderFieldsPoint _ value = value

type WipFieldsPointOnCurve = Parts.FieldsPointOnCurve
renderFieldsPointOnCurve :: Span.RenderedStrings -> WipFieldsPointOnCurve -> Parts.FieldsPointOnCurve
renderFieldsPointOnCurve _ value = value

type WipFieldsPointOnPlanarCurvePair = Parts.FieldsPointOnPlanarCurvePair
renderFieldsPointOnPlanarCurvePair :: Span.RenderedStrings -> WipFieldsPointOnPlanarCurvePair -> Parts.FieldsPointOnPlanarCurvePair
renderFieldsPointOnPlanarCurvePair _ value = value

type WipFieldsPointOnPlanarCurvePairRange = Parts.FieldsPointOnPlanarCurvePairRange
renderFieldsPointOnPlanarCurvePairRange :: Span.RenderedStrings -> WipFieldsPointOnPlanarCurvePairRange -> Parts.FieldsPointOnPlanarCurvePairRange
renderFieldsPointOnPlanarCurvePairRange _ value = value

type WipFieldsPointOnPlanarCurvePairValue = Parts.FieldsPointOnPlanarCurvePairValue
renderFieldsPointOnPlanarCurvePairValue :: Span.RenderedStrings -> WipFieldsPointOnPlanarCurvePairValue -> Parts.FieldsPointOnPlanarCurvePairValue
renderFieldsPointOnPlanarCurvePairValue _ value = value

type WipFieldsPointOnSurface = Parts.FieldsPointOnSurface
renderFieldsPointOnSurface :: Span.RenderedStrings -> WipFieldsPointOnSurface -> Parts.FieldsPointOnSurface
renderFieldsPointOnSurface _ value = value

type WipFieldsPointOnSurfacePair = Parts.FieldsPointOnSurfacePair
renderFieldsPointOnSurfacePair :: Span.RenderedStrings -> WipFieldsPointOnSurfacePair -> Parts.FieldsPointOnSurfacePair
renderFieldsPointOnSurfacePair _ value = value

type WipFieldsPointOnSurfacePairRange = Parts.FieldsPointOnSurfacePairRange
renderFieldsPointOnSurfacePairRange :: Span.RenderedStrings -> WipFieldsPointOnSurfacePairRange -> Parts.FieldsPointOnSurfacePairRange
renderFieldsPointOnSurfacePairRange _ value = value

type WipFieldsPointOnSurfacePairValue = Parts.FieldsPointOnSurfacePairValue
renderFieldsPointOnSurfacePairValue :: Span.RenderedStrings -> WipFieldsPointOnSurfacePairValue -> Parts.FieldsPointOnSurfacePairValue
renderFieldsPointOnSurfacePairValue _ value = value

type WipFieldsPointPlacementShapeRepresentation = Parts.FieldsPointPlacementShapeRepresentation
renderFieldsPointPlacementShapeRepresentation :: Span.RenderedStrings -> WipFieldsPointPlacementShapeRepresentation -> Parts.FieldsPointPlacementShapeRepresentation
renderFieldsPointPlacementShapeRepresentation _ value = value

type WipFieldsPointReplica = Parts.FieldsPointReplica
renderFieldsPointReplica :: Span.RenderedStrings -> WipFieldsPointReplica -> Parts.FieldsPointReplica
renderFieldsPointReplica _ value = value

data WipFieldsPointStyle
  = WipFieldsPointStyle
      { name :: !(WipLabel)
      , marker :: !(Domain.MarkerSelect)
      , markerSize :: !(WipSizeSelect)
      , markerColour :: !(M.Ref (Domain.Colour))
      }

renderFieldsPointStyle :: Span.RenderedStrings -> WipFieldsPointStyle -> Parts.FieldsPointStyle
renderFieldsPointStyle strings (WipFieldsPointStyle field_name field_marker field_markerSize field_markerColour) =
  Parts.FieldsPointStyle (renderLabel strings field_name) (field_marker) (renderSizeSelect strings field_markerSize) (field_markerColour)

type WipFieldsPolyLoop = Parts.FieldsPolyLoop
renderFieldsPolyLoop :: Span.RenderedStrings -> WipFieldsPolyLoop -> Parts.FieldsPolyLoop
renderFieldsPolyLoop _ value = value

type WipFieldsPolyline = Parts.FieldsPolyline
renderFieldsPolyline :: Span.RenderedStrings -> WipFieldsPolyline -> Parts.FieldsPolyline
renderFieldsPolyline _ value = value

type WipFieldsPositionTolerance = Parts.FieldsPositionTolerance
renderFieldsPositionTolerance :: Span.RenderedStrings -> WipFieldsPositionTolerance -> Parts.FieldsPositionTolerance
renderFieldsPositionTolerance _ value = value

type WipFieldsPowerExpression = Parts.FieldsPowerExpression
renderFieldsPowerExpression :: Span.RenderedStrings -> WipFieldsPowerExpression -> Parts.FieldsPowerExpression
renderFieldsPowerExpression _ value = value

type WipFieldsPreDefinedColour = Parts.FieldsPreDefinedColour
renderFieldsPreDefinedColour :: Span.RenderedStrings -> WipFieldsPreDefinedColour -> Parts.FieldsPreDefinedColour
renderFieldsPreDefinedColour _ value = value

type WipFieldsPreDefinedCurveFont = Parts.FieldsPreDefinedCurveFont
renderFieldsPreDefinedCurveFont :: Span.RenderedStrings -> WipFieldsPreDefinedCurveFont -> Parts.FieldsPreDefinedCurveFont
renderFieldsPreDefinedCurveFont _ value = value

type WipFieldsPreDefinedDimensionSymbol = Parts.FieldsPreDefinedDimensionSymbol
renderFieldsPreDefinedDimensionSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedDimensionSymbol -> Parts.FieldsPreDefinedDimensionSymbol
renderFieldsPreDefinedDimensionSymbol _ value = value

type WipFieldsPreDefinedGeometricalToleranceSymbol = Parts.FieldsPreDefinedGeometricalToleranceSymbol
renderFieldsPreDefinedGeometricalToleranceSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedGeometricalToleranceSymbol -> Parts.FieldsPreDefinedGeometricalToleranceSymbol
renderFieldsPreDefinedGeometricalToleranceSymbol _ value = value

data WipFieldsPreDefinedItem
  = WipFieldsPreDefinedItem
      { name :: !(WipLabel)
      }

renderFieldsPreDefinedItem :: Span.RenderedStrings -> WipFieldsPreDefinedItem -> Parts.FieldsPreDefinedItem
renderFieldsPreDefinedItem strings (WipFieldsPreDefinedItem field_name) =
  Parts.FieldsPreDefinedItem (renderLabel strings field_name)

type WipFieldsPreDefinedMarker = Parts.FieldsPreDefinedMarker
renderFieldsPreDefinedMarker :: Span.RenderedStrings -> WipFieldsPreDefinedMarker -> Parts.FieldsPreDefinedMarker
renderFieldsPreDefinedMarker _ value = value

type WipFieldsPreDefinedPointMarkerSymbol = Parts.FieldsPreDefinedPointMarkerSymbol
renderFieldsPreDefinedPointMarkerSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedPointMarkerSymbol -> Parts.FieldsPreDefinedPointMarkerSymbol
renderFieldsPreDefinedPointMarkerSymbol _ value = value

type WipFieldsPreDefinedPresentationStyle = Parts.FieldsPreDefinedPresentationStyle
renderFieldsPreDefinedPresentationStyle :: Span.RenderedStrings -> WipFieldsPreDefinedPresentationStyle -> Parts.FieldsPreDefinedPresentationStyle
renderFieldsPreDefinedPresentationStyle _ value = value

type WipFieldsPreDefinedSurfaceConditionSymbol = Parts.FieldsPreDefinedSurfaceConditionSymbol
renderFieldsPreDefinedSurfaceConditionSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedSurfaceConditionSymbol -> Parts.FieldsPreDefinedSurfaceConditionSymbol
renderFieldsPreDefinedSurfaceConditionSymbol _ value = value

type WipFieldsPreDefinedSymbol = Parts.FieldsPreDefinedSymbol
renderFieldsPreDefinedSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedSymbol -> Parts.FieldsPreDefinedSymbol
renderFieldsPreDefinedSymbol _ value = value

type WipFieldsPreDefinedTerminatorSymbol = Parts.FieldsPreDefinedTerminatorSymbol
renderFieldsPreDefinedTerminatorSymbol :: Span.RenderedStrings -> WipFieldsPreDefinedTerminatorSymbol -> Parts.FieldsPreDefinedTerminatorSymbol
renderFieldsPreDefinedTerminatorSymbol _ value = value

type WipFieldsPreDefinedTextFont = Parts.FieldsPreDefinedTextFont
renderFieldsPreDefinedTextFont :: Span.RenderedStrings -> WipFieldsPreDefinedTextFont -> Parts.FieldsPreDefinedTextFont
renderFieldsPreDefinedTextFont _ value = value

type WipFieldsPrecisionQualifier = Parts.FieldsPrecisionQualifier
renderFieldsPrecisionQualifier :: Span.RenderedStrings -> WipFieldsPrecisionQualifier -> Parts.FieldsPrecisionQualifier
renderFieldsPrecisionQualifier _ value = value

type WipFieldsPresentationArea = Parts.FieldsPresentationArea
renderFieldsPresentationArea :: Span.RenderedStrings -> WipFieldsPresentationArea -> Parts.FieldsPresentationArea
renderFieldsPresentationArea _ value = value

data WipFieldsPresentationLayerAssignment
  = WipFieldsPresentationLayerAssignment
      { name :: !(WipLabel)
      , description :: !(WipText)
      , assignedItems :: !(S.SmallArray (Domain.LayeredItem))
      }

renderFieldsPresentationLayerAssignment :: Span.RenderedStrings -> WipFieldsPresentationLayerAssignment -> Parts.FieldsPresentationLayerAssignment
renderFieldsPresentationLayerAssignment strings (WipFieldsPresentationLayerAssignment field_name field_description field_assignedItems) =
  Parts.FieldsPresentationLayerAssignment (renderLabel strings field_name) (renderText strings field_description) (field_assignedItems)

type WipFieldsPresentationRepresentation = Parts.FieldsPresentationRepresentation
renderFieldsPresentationRepresentation :: Span.RenderedStrings -> WipFieldsPresentationRepresentation -> Parts.FieldsPresentationRepresentation
renderFieldsPresentationRepresentation _ value = value

type WipFieldsPresentationSet = Parts.FieldsPresentationSet
renderFieldsPresentationSet :: Span.RenderedStrings -> WipFieldsPresentationSet -> Parts.FieldsPresentationSet
renderFieldsPresentationSet _ value = value

type WipFieldsPresentationSize = Parts.FieldsPresentationSize
renderFieldsPresentationSize :: Span.RenderedStrings -> WipFieldsPresentationSize -> Parts.FieldsPresentationSize
renderFieldsPresentationSize _ value = value

type WipFieldsPresentationStyleAssignment = Parts.FieldsPresentationStyleAssignment
renderFieldsPresentationStyleAssignment :: Span.RenderedStrings -> WipFieldsPresentationStyleAssignment -> Parts.FieldsPresentationStyleAssignment
renderFieldsPresentationStyleAssignment _ value = value

type WipFieldsPresentationStyleByContext = Parts.FieldsPresentationStyleByContext
renderFieldsPresentationStyleByContext :: Span.RenderedStrings -> WipFieldsPresentationStyleByContext -> Parts.FieldsPresentationStyleByContext
renderFieldsPresentationStyleByContext _ value = value

type WipFieldsPresentationView = Parts.FieldsPresentationView
renderFieldsPresentationView :: Span.RenderedStrings -> WipFieldsPresentationView -> Parts.FieldsPresentationView
renderFieldsPresentationView _ value = value

type WipFieldsPresentedItem = Parts.FieldsPresentedItem
renderFieldsPresentedItem :: Span.RenderedStrings -> WipFieldsPresentedItem -> Parts.FieldsPresentedItem
renderFieldsPresentedItem _ value = value

type WipFieldsPresentedItemRepresentation = Parts.FieldsPresentedItemRepresentation
renderFieldsPresentedItemRepresentation :: Span.RenderedStrings -> WipFieldsPresentedItemRepresentation -> Parts.FieldsPresentedItemRepresentation
renderFieldsPresentedItemRepresentation _ value = value

type WipFieldsPrismaticPair = Parts.FieldsPrismaticPair
renderFieldsPrismaticPair :: Span.RenderedStrings -> WipFieldsPrismaticPair -> Parts.FieldsPrismaticPair
renderFieldsPrismaticPair _ value = value

type WipFieldsPrismaticPairRange = Parts.FieldsPrismaticPairRange
renderFieldsPrismaticPairRange :: Span.RenderedStrings -> WipFieldsPrismaticPairRange -> Parts.FieldsPrismaticPairRange
renderFieldsPrismaticPairRange _ value = value

type WipFieldsPrismaticPairValue = Parts.FieldsPrismaticPairValue
renderFieldsPrismaticPairValue :: Span.RenderedStrings -> WipFieldsPrismaticPairValue -> Parts.FieldsPrismaticPairValue
renderFieldsPrismaticPairValue _ value = value

type WipFieldsProcessOperation = Parts.FieldsProcessOperation
renderFieldsProcessOperation :: Span.RenderedStrings -> WipFieldsProcessOperation -> Parts.FieldsProcessOperation
renderFieldsProcessOperation _ value = value

type WipFieldsProcessPlan = Parts.FieldsProcessPlan
renderFieldsProcessPlan :: Span.RenderedStrings -> WipFieldsProcessPlan -> Parts.FieldsProcessPlan
renderFieldsProcessPlan _ value = value

data WipFieldsProcessProductAssociation
  = WipFieldsProcessProductAssociation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , definedProduct :: !(Domain.CharacterizedProductDefinition)
      , process :: !(M.Ref (Domain.ProductDefinitionProcess))
      }

renderFieldsProcessProductAssociation :: Span.RenderedStrings -> WipFieldsProcessProductAssociation -> Parts.FieldsProcessProductAssociation
renderFieldsProcessProductAssociation strings (WipFieldsProcessProductAssociation field_name field_description field_definedProduct field_process) =
  Parts.FieldsProcessProductAssociation (renderLabel strings field_name) (renderText strings field_description) (field_definedProduct) (field_process)

data WipFieldsProcessPropertyAssociation
  = WipFieldsProcessPropertyAssociation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , process :: !(M.Ref (Domain.PropertyProcess))
      , propertyOrShape :: !(Domain.PropertyOrShapeSelect)
      }

renderFieldsProcessPropertyAssociation :: Span.RenderedStrings -> WipFieldsProcessPropertyAssociation -> Parts.FieldsProcessPropertyAssociation
renderFieldsProcessPropertyAssociation strings (WipFieldsProcessPropertyAssociation field_name field_description field_process field_propertyOrShape) =
  Parts.FieldsProcessPropertyAssociation (renderLabel strings field_name) (renderText strings field_description) (field_process) (field_propertyOrShape)

data WipFieldsProduct
  = WipFieldsProduct
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , frameOfReference :: !(A.PrimArray (M.Ref (Domain.ProductContext)))
      }

renderFieldsProduct :: Span.RenderedStrings -> WipFieldsProduct -> Parts.FieldsProduct
renderFieldsProduct strings (WipFieldsProduct field_id field_name field_description field_frameOfReference) =
  Parts.FieldsProduct (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_frameOfReference)

data WipFieldsProductCategory
  = WipFieldsProductCategory
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsProductCategory :: Span.RenderedStrings -> WipFieldsProductCategory -> Parts.FieldsProductCategory
renderFieldsProductCategory strings (WipFieldsProductCategory field_name field_description) =
  Parts.FieldsProductCategory (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsProductCategoryRelationship
  = WipFieldsProductCategoryRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , category :: !(M.Ref (Domain.ProductCategory))
      , subCategory :: !(M.Ref (Domain.ProductCategory))
      }

renderFieldsProductCategoryRelationship :: Span.RenderedStrings -> WipFieldsProductCategoryRelationship -> Parts.FieldsProductCategoryRelationship
renderFieldsProductCategoryRelationship strings (WipFieldsProductCategoryRelationship field_name field_description field_category field_subCategory) =
  Parts.FieldsProductCategoryRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_category) (field_subCategory)

type WipFieldsProductClass = Parts.FieldsProductClass
renderFieldsProductClass :: Span.RenderedStrings -> WipFieldsProductClass -> Parts.FieldsProductClass
renderFieldsProductClass _ value = value

data WipFieldsProductConcept
  = WipFieldsProductConcept
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , marketContext :: !(M.Ref (Domain.ProductConceptContext))
      }

renderFieldsProductConcept :: Span.RenderedStrings -> WipFieldsProductConcept -> Parts.FieldsProductConcept
renderFieldsProductConcept strings (WipFieldsProductConcept field_id field_name field_description field_marketContext) =
  Parts.FieldsProductConcept (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_marketContext)

data WipFieldsProductConceptContext
  = WipFieldsProductConceptContext
      { marketSegmentType :: !(WipLabel)
      }

renderFieldsProductConceptContext :: Span.RenderedStrings -> WipFieldsProductConceptContext -> Parts.FieldsProductConceptContext
renderFieldsProductConceptContext strings (WipFieldsProductConceptContext field_marketSegmentType) =
  Parts.FieldsProductConceptContext (renderLabel strings field_marketSegmentType)

data WipFieldsProductConceptFeature
  = WipFieldsProductConceptFeature
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsProductConceptFeature :: Span.RenderedStrings -> WipFieldsProductConceptFeature -> Parts.FieldsProductConceptFeature
renderFieldsProductConceptFeature strings (WipFieldsProductConceptFeature field_id field_name field_description) =
  Parts.FieldsProductConceptFeature (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsProductConceptFeatureAssociation
  = WipFieldsProductConceptFeatureAssociation
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , concept :: !(M.Ref (Domain.ProductConcept))
      , feature :: !(M.Ref (Domain.ProductConceptFeature))
      }

renderFieldsProductConceptFeatureAssociation :: Span.RenderedStrings -> WipFieldsProductConceptFeatureAssociation -> Parts.FieldsProductConceptFeatureAssociation
renderFieldsProductConceptFeatureAssociation strings (WipFieldsProductConceptFeatureAssociation field_name field_description field_concept field_feature) =
  Parts.FieldsProductConceptFeatureAssociation (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_concept) (field_feature)

type WipFieldsProductConceptFeatureCategory = Parts.FieldsProductConceptFeatureCategory
renderFieldsProductConceptFeatureCategory :: Span.RenderedStrings -> WipFieldsProductConceptFeatureCategory -> Parts.FieldsProductConceptFeatureCategory
renderFieldsProductConceptFeatureCategory _ value = value

type WipFieldsProductConceptFeatureCategoryUsage = Parts.FieldsProductConceptFeatureCategoryUsage
renderFieldsProductConceptFeatureCategoryUsage :: Span.RenderedStrings -> WipFieldsProductConceptFeatureCategoryUsage -> Parts.FieldsProductConceptFeatureCategoryUsage
renderFieldsProductConceptFeatureCategoryUsage _ value = value

data WipFieldsProductConceptRelationship
  = WipFieldsProductConceptRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductConcept :: !(M.Ref (Domain.ProductConcept))
      , relatedProductConcept :: !(M.Ref (Domain.ProductConcept))
      }

renderFieldsProductConceptRelationship :: Span.RenderedStrings -> WipFieldsProductConceptRelationship -> Parts.FieldsProductConceptRelationship
renderFieldsProductConceptRelationship strings (WipFieldsProductConceptRelationship field_name field_description field_relatingProductConcept field_relatedProductConcept) =
  Parts.FieldsProductConceptRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductConcept) (field_relatedProductConcept)

data WipFieldsProductContext
  = WipFieldsProductContext
      { disciplineType :: !(WipLabel)
      }

renderFieldsProductContext :: Span.RenderedStrings -> WipFieldsProductContext -> Parts.FieldsProductContext
renderFieldsProductContext strings (WipFieldsProductContext field_disciplineType) =
  Parts.FieldsProductContext (renderLabel strings field_disciplineType)

data WipFieldsProductDefinition
  = WipFieldsProductDefinition
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , formation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , frameOfReference :: !(M.Ref (Domain.ProductDefinitionContext))
      }

renderFieldsProductDefinition :: Span.RenderedStrings -> WipFieldsProductDefinition -> Parts.FieldsProductDefinition
renderFieldsProductDefinition strings (WipFieldsProductDefinition field_id field_description field_formation field_frameOfReference) =
  Parts.FieldsProductDefinition (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_formation) (field_frameOfReference)

data WipFieldsProductDefinitionContext
  = WipFieldsProductDefinitionContext
      { lifeCycleStage :: !(WipLabel)
      }

renderFieldsProductDefinitionContext :: Span.RenderedStrings -> WipFieldsProductDefinitionContext -> Parts.FieldsProductDefinitionContext
renderFieldsProductDefinitionContext strings (WipFieldsProductDefinitionContext field_lifeCycleStage) =
  Parts.FieldsProductDefinitionContext (renderLabel strings field_lifeCycleStage)

type WipFieldsProductDefinitionContextAssociation = Parts.FieldsProductDefinitionContextAssociation
renderFieldsProductDefinitionContextAssociation :: Span.RenderedStrings -> WipFieldsProductDefinitionContextAssociation -> Parts.FieldsProductDefinitionContextAssociation
renderFieldsProductDefinitionContextAssociation _ value = value

data WipFieldsProductDefinitionContextRole
  = WipFieldsProductDefinitionContextRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsProductDefinitionContextRole :: Span.RenderedStrings -> WipFieldsProductDefinitionContextRole -> Parts.FieldsProductDefinitionContextRole
renderFieldsProductDefinitionContextRole strings (WipFieldsProductDefinitionContextRole field_name field_description) =
  Parts.FieldsProductDefinitionContextRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsProductDefinitionEffectivity = Parts.FieldsProductDefinitionEffectivity
renderFieldsProductDefinitionEffectivity :: Span.RenderedStrings -> WipFieldsProductDefinitionEffectivity -> Parts.FieldsProductDefinitionEffectivity
renderFieldsProductDefinitionEffectivity _ value = value

data WipFieldsProductDefinitionFormation
  = WipFieldsProductDefinitionFormation
      { id :: !(WipIdentifier)
      , description :: !(P.Maybe (WipText))
      , ofProduct :: !(M.Ref (Domain.Product))
      }

renderFieldsProductDefinitionFormation :: Span.RenderedStrings -> WipFieldsProductDefinitionFormation -> Parts.FieldsProductDefinitionFormation
renderFieldsProductDefinitionFormation strings (WipFieldsProductDefinitionFormation field_id field_description field_ofProduct) =
  Parts.FieldsProductDefinitionFormation (renderIdentifier strings field_id) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofProduct)

data WipFieldsProductDefinitionFormationRelationship
  = WipFieldsProductDefinitionFormationRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinitionFormation :: !(M.Ref (Domain.ProductDefinitionFormation))
      , relatedProductDefinitionFormation :: !(M.Ref (Domain.ProductDefinitionFormation))
      }

renderFieldsProductDefinitionFormationRelationship :: Span.RenderedStrings -> WipFieldsProductDefinitionFormationRelationship -> Parts.FieldsProductDefinitionFormationRelationship
renderFieldsProductDefinitionFormationRelationship strings (WipFieldsProductDefinitionFormationRelationship field_id field_name field_description field_relatingProductDefinitionFormation field_relatedProductDefinitionFormation) =
  Parts.FieldsProductDefinitionFormationRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinitionFormation) (field_relatedProductDefinitionFormation)

type WipFieldsProductDefinitionFormationWithSpecifiedSource = Parts.FieldsProductDefinitionFormationWithSpecifiedSource
renderFieldsProductDefinitionFormationWithSpecifiedSource :: Span.RenderedStrings -> WipFieldsProductDefinitionFormationWithSpecifiedSource -> Parts.FieldsProductDefinitionFormationWithSpecifiedSource
renderFieldsProductDefinitionFormationWithSpecifiedSource _ value = value

data WipFieldsProductDefinitionOccurrenceRelationship
  = WipFieldsProductDefinitionOccurrenceRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , occurrence :: !(M.Ref (Domain.ProductDefinition))
      , occurrenceUsage :: !(M.Ref (Domain.AssemblyComponentUsage))
      }

renderFieldsProductDefinitionOccurrenceRelationship :: Span.RenderedStrings -> WipFieldsProductDefinitionOccurrenceRelationship -> Parts.FieldsProductDefinitionOccurrenceRelationship
renderFieldsProductDefinitionOccurrenceRelationship strings (WipFieldsProductDefinitionOccurrenceRelationship field_name field_description field_occurrence field_occurrenceUsage) =
  Parts.FieldsProductDefinitionOccurrenceRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_occurrence) (field_occurrenceUsage)

data WipFieldsProductDefinitionProcess
  = WipFieldsProductDefinitionProcess
      { identification :: !(WipIdentifier)
      }

renderFieldsProductDefinitionProcess :: Span.RenderedStrings -> WipFieldsProductDefinitionProcess -> Parts.FieldsProductDefinitionProcess
renderFieldsProductDefinitionProcess strings (WipFieldsProductDefinitionProcess field_identification) =
  Parts.FieldsProductDefinitionProcess (renderIdentifier strings field_identification)

data WipFieldsProductDefinitionRelationship
  = WipFieldsProductDefinitionRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      , relatedProductDefinition :: !(M.Ref (Domain.ProductDefinition))
      }

renderFieldsProductDefinitionRelationship :: Span.RenderedStrings -> WipFieldsProductDefinitionRelationship -> Parts.FieldsProductDefinitionRelationship
renderFieldsProductDefinitionRelationship strings (WipFieldsProductDefinitionRelationship field_id field_name field_description field_relatingProductDefinition field_relatedProductDefinition) =
  Parts.FieldsProductDefinitionRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingProductDefinition) (field_relatedProductDefinition)

type WipFieldsProductDefinitionResource = Parts.FieldsProductDefinitionResource
renderFieldsProductDefinitionResource :: Span.RenderedStrings -> WipFieldsProductDefinitionResource -> Parts.FieldsProductDefinitionResource
renderFieldsProductDefinitionResource _ value = value

type WipFieldsProductDefinitionShape = Parts.FieldsProductDefinitionShape
renderFieldsProductDefinitionShape :: Span.RenderedStrings -> WipFieldsProductDefinitionShape -> Parts.FieldsProductDefinitionShape
renderFieldsProductDefinitionShape _ value = value

data WipFieldsProductDefinitionSubstitute
  = WipFieldsProductDefinitionSubstitute
      { description :: !(P.Maybe (WipText))
      , contextRelationship :: !(M.Ref (Domain.ProductDefinitionRelationship))
      , substituteDefinition :: !(M.Ref (Domain.ProductDefinition))
      }

renderFieldsProductDefinitionSubstitute :: Span.RenderedStrings -> WipFieldsProductDefinitionSubstitute -> Parts.FieldsProductDefinitionSubstitute
renderFieldsProductDefinitionSubstitute strings (WipFieldsProductDefinitionSubstitute field_description field_contextRelationship field_substituteDefinition) =
  Parts.FieldsProductDefinitionSubstitute (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_contextRelationship) (field_substituteDefinition)

type WipFieldsProductDefinitionUsage = Parts.FieldsProductDefinitionUsage
renderFieldsProductDefinitionUsage :: Span.RenderedStrings -> WipFieldsProductDefinitionUsage -> Parts.FieldsProductDefinitionUsage
renderFieldsProductDefinitionUsage _ value = value

type WipFieldsProductDefinitionWithAssociatedDocuments = Parts.FieldsProductDefinitionWithAssociatedDocuments
renderFieldsProductDefinitionWithAssociatedDocuments :: Span.RenderedStrings -> WipFieldsProductDefinitionWithAssociatedDocuments -> Parts.FieldsProductDefinitionWithAssociatedDocuments
renderFieldsProductDefinitionWithAssociatedDocuments _ value = value

type WipFieldsProductIdentification = Parts.FieldsProductIdentification
renderFieldsProductIdentification :: Span.RenderedStrings -> WipFieldsProductIdentification -> Parts.FieldsProductIdentification
renderFieldsProductIdentification _ value = value

type WipFieldsProductProcessPlan = Parts.FieldsProductProcessPlan
renderFieldsProductProcessPlan :: Span.RenderedStrings -> WipFieldsProductProcessPlan -> Parts.FieldsProductProcessPlan
renderFieldsProductProcessPlan _ value = value

type WipFieldsProductRelatedProductCategory = Parts.FieldsProductRelatedProductCategory
renderFieldsProductRelatedProductCategory :: Span.RenderedStrings -> WipFieldsProductRelatedProductCategory -> Parts.FieldsProductRelatedProductCategory
renderFieldsProductRelatedProductCategory _ value = value

type WipFieldsProductSpecification = Parts.FieldsProductSpecification
renderFieldsProductSpecification :: Span.RenderedStrings -> WipFieldsProductSpecification -> Parts.FieldsProductSpecification
renderFieldsProductSpecification _ value = value

type WipFieldsProjectedZoneDefinition = Parts.FieldsProjectedZoneDefinition
renderFieldsProjectedZoneDefinition :: Span.RenderedStrings -> WipFieldsProjectedZoneDefinition -> Parts.FieldsProjectedZoneDefinition
renderFieldsProjectedZoneDefinition _ value = value

type WipFieldsProjectionCurve = Parts.FieldsProjectionCurve
renderFieldsProjectionCurve :: Span.RenderedStrings -> WipFieldsProjectionCurve -> Parts.FieldsProjectionCurve
renderFieldsProjectionCurve _ value = value

type WipFieldsProjectionDirectedCallout = Parts.FieldsProjectionDirectedCallout
renderFieldsProjectionDirectedCallout :: Span.RenderedStrings -> WipFieldsProjectionDirectedCallout -> Parts.FieldsProjectionDirectedCallout
renderFieldsProjectionDirectedCallout _ value = value

type WipFieldsPromissoryUsageOccurrence = Parts.FieldsPromissoryUsageOccurrence
renderFieldsPromissoryUsageOccurrence :: Span.RenderedStrings -> WipFieldsPromissoryUsageOccurrence -> Parts.FieldsPromissoryUsageOccurrence
renderFieldsPromissoryUsageOccurrence _ value = value

data WipFieldsPropertyDefinition
  = WipFieldsPropertyDefinition
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , definition :: !(Domain.CharacterizedDefinition)
      }

renderFieldsPropertyDefinition :: Span.RenderedStrings -> WipFieldsPropertyDefinition -> Parts.FieldsPropertyDefinition
renderFieldsPropertyDefinition strings (WipFieldsPropertyDefinition field_name field_description field_definition) =
  Parts.FieldsPropertyDefinition (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_definition)

data WipFieldsPropertyDefinitionRelationship
  = WipFieldsPropertyDefinitionRelationship
      { name :: !(WipLabel)
      , description :: !(WipText)
      , relatingPropertyDefinition :: !(M.Ref (Domain.PropertyDefinition))
      , relatedPropertyDefinition :: !(M.Ref (Domain.PropertyDefinition))
      }

renderFieldsPropertyDefinitionRelationship :: Span.RenderedStrings -> WipFieldsPropertyDefinitionRelationship -> Parts.FieldsPropertyDefinitionRelationship
renderFieldsPropertyDefinitionRelationship strings (WipFieldsPropertyDefinitionRelationship field_name field_description field_relatingPropertyDefinition field_relatedPropertyDefinition) =
  Parts.FieldsPropertyDefinitionRelationship (renderLabel strings field_name) (renderText strings field_description) (field_relatingPropertyDefinition) (field_relatedPropertyDefinition)

type WipFieldsPropertyDefinitionRepresentation = Parts.FieldsPropertyDefinitionRepresentation
renderFieldsPropertyDefinitionRepresentation :: Span.RenderedStrings -> WipFieldsPropertyDefinitionRepresentation -> Parts.FieldsPropertyDefinitionRepresentation
renderFieldsPropertyDefinitionRepresentation _ value = value

data WipFieldsPropertyProcess
  = WipFieldsPropertyProcess
      { identification :: !(WipIdentifier)
      }

renderFieldsPropertyProcess :: Span.RenderedStrings -> WipFieldsPropertyProcess -> Parts.FieldsPropertyProcess
renderFieldsPropertyProcess strings (WipFieldsPropertyProcess field_identification) =
  Parts.FieldsPropertyProcess (renderIdentifier strings field_identification)

type WipFieldsQualifiedRepresentationItem = Parts.FieldsQualifiedRepresentationItem
renderFieldsQualifiedRepresentationItem :: Span.RenderedStrings -> WipFieldsQualifiedRepresentationItem -> Parts.FieldsQualifiedRepresentationItem
renderFieldsQualifiedRepresentationItem _ value = value

data WipFieldsQualitativeUncertainty
  = WipFieldsQualitativeUncertainty
      { uncertaintyValue :: !(WipText)
      }

renderFieldsQualitativeUncertainty :: Span.RenderedStrings -> WipFieldsQualitativeUncertainty -> Parts.FieldsQualitativeUncertainty
renderFieldsQualitativeUncertainty strings (WipFieldsQualitativeUncertainty field_uncertaintyValue) =
  Parts.FieldsQualitativeUncertainty (renderText strings field_uncertaintyValue)

type WipFieldsQuantifiedAssemblyComponentUsage = Parts.FieldsQuantifiedAssemblyComponentUsage
renderFieldsQuantifiedAssemblyComponentUsage :: Span.RenderedStrings -> WipFieldsQuantifiedAssemblyComponentUsage -> Parts.FieldsQuantifiedAssemblyComponentUsage
renderFieldsQuantifiedAssemblyComponentUsage _ value = value

type WipFieldsQuasiUniformCurve = Parts.FieldsQuasiUniformCurve
renderFieldsQuasiUniformCurve :: Span.RenderedStrings -> WipFieldsQuasiUniformCurve -> Parts.FieldsQuasiUniformCurve
renderFieldsQuasiUniformCurve _ value = value

type WipFieldsQuasiUniformSurface = Parts.FieldsQuasiUniformSurface
renderFieldsQuasiUniformSurface :: Span.RenderedStrings -> WipFieldsQuasiUniformSurface -> Parts.FieldsQuasiUniformSurface
renderFieldsQuasiUniformSurface _ value = value

type WipFieldsRackAndPinionPair = Parts.FieldsRackAndPinionPair
renderFieldsRackAndPinionPair :: Span.RenderedStrings -> WipFieldsRackAndPinionPair -> Parts.FieldsRackAndPinionPair
renderFieldsRackAndPinionPair _ value = value

type WipFieldsRackAndPinionPairRange = Parts.FieldsRackAndPinionPairRange
renderFieldsRackAndPinionPairRange :: Span.RenderedStrings -> WipFieldsRackAndPinionPairRange -> Parts.FieldsRackAndPinionPairRange
renderFieldsRackAndPinionPairRange _ value = value

type WipFieldsRackAndPinionPairValue = Parts.FieldsRackAndPinionPairValue
renderFieldsRackAndPinionPairValue :: Span.RenderedStrings -> WipFieldsRackAndPinionPairValue -> Parts.FieldsRackAndPinionPairValue
renderFieldsRackAndPinionPairValue _ value = value

type WipFieldsRadiusDimension = Parts.FieldsRadiusDimension
renderFieldsRadiusDimension :: Span.RenderedStrings -> WipFieldsRadiusDimension -> Parts.FieldsRadiusDimension
renderFieldsRadiusDimension _ value = value

type WipFieldsRatioMeasureWithUnit = Parts.FieldsRatioMeasureWithUnit
renderFieldsRatioMeasureWithUnit :: Span.RenderedStrings -> WipFieldsRatioMeasureWithUnit -> Parts.FieldsRatioMeasureWithUnit
renderFieldsRatioMeasureWithUnit _ value = value

type WipFieldsRatioUnit = Parts.FieldsRatioUnit
renderFieldsRatioUnit :: Span.RenderedStrings -> WipFieldsRatioUnit -> Parts.FieldsRatioUnit
renderFieldsRatioUnit _ value = value

type WipFieldsRationalBSplineCurve = Parts.FieldsRationalBSplineCurve
renderFieldsRationalBSplineCurve :: Span.RenderedStrings -> WipFieldsRationalBSplineCurve -> Parts.FieldsRationalBSplineCurve
renderFieldsRationalBSplineCurve _ value = value

type WipFieldsRationalBSplineSurface = Parts.FieldsRationalBSplineSurface
renderFieldsRationalBSplineSurface :: Span.RenderedStrings -> WipFieldsRationalBSplineSurface -> Parts.FieldsRationalBSplineSurface
renderFieldsRationalBSplineSurface _ value = value

type WipFieldsRealDefinedFunction = Parts.FieldsRealDefinedFunction
renderFieldsRealDefinedFunction :: Span.RenderedStrings -> WipFieldsRealDefinedFunction -> Parts.FieldsRealDefinedFunction
renderFieldsRealDefinedFunction _ value = value

type WipFieldsRealLiteral = Parts.FieldsRealLiteral
renderFieldsRealLiteral :: Span.RenderedStrings -> WipFieldsRealLiteral -> Parts.FieldsRealLiteral
renderFieldsRealLiteral _ value = value

type WipFieldsRealNumericVariable = Parts.FieldsRealNumericVariable
renderFieldsRealNumericVariable :: Span.RenderedStrings -> WipFieldsRealNumericVariable -> Parts.FieldsRealNumericVariable
renderFieldsRealNumericVariable _ value = value

type WipFieldsRectangularClosedProfile = Parts.FieldsRectangularClosedProfile
renderFieldsRectangularClosedProfile :: Span.RenderedStrings -> WipFieldsRectangularClosedProfile -> Parts.FieldsRectangularClosedProfile
renderFieldsRectangularClosedProfile _ value = value

type WipFieldsRectangularCompositeSurface = Parts.FieldsRectangularCompositeSurface
renderFieldsRectangularCompositeSurface :: Span.RenderedStrings -> WipFieldsRectangularCompositeSurface -> Parts.FieldsRectangularCompositeSurface
renderFieldsRectangularCompositeSurface _ value = value

type WipFieldsRectangularPattern = Parts.FieldsRectangularPattern
renderFieldsRectangularPattern :: Span.RenderedStrings -> WipFieldsRectangularPattern -> Parts.FieldsRectangularPattern
renderFieldsRectangularPattern _ value = value

type WipFieldsRectangularTrimmedSurface = Parts.FieldsRectangularTrimmedSurface
renderFieldsRectangularTrimmedSurface :: Span.RenderedStrings -> WipFieldsRectangularTrimmedSurface -> Parts.FieldsRectangularTrimmedSurface
renderFieldsRectangularTrimmedSurface _ value = value

type WipFieldsReferencedModifiedDatum = Parts.FieldsReferencedModifiedDatum
renderFieldsReferencedModifiedDatum :: Span.RenderedStrings -> WipFieldsReferencedModifiedDatum -> Parts.FieldsReferencedModifiedDatum
renderFieldsReferencedModifiedDatum _ value = value

type WipFieldsRelativeEventOccurrence = Parts.FieldsRelativeEventOccurrence
renderFieldsRelativeEventOccurrence :: Span.RenderedStrings -> WipFieldsRelativeEventOccurrence -> Parts.FieldsRelativeEventOccurrence
renderFieldsRelativeEventOccurrence _ value = value

type WipFieldsRepItemGroup = Parts.FieldsRepItemGroup
renderFieldsRepItemGroup :: Span.RenderedStrings -> WipFieldsRepItemGroup -> Parts.FieldsRepItemGroup
renderFieldsRepItemGroup _ value = value

type WipFieldsReparametrisedCompositeCurveSegment = Parts.FieldsReparametrisedCompositeCurveSegment
renderFieldsReparametrisedCompositeCurveSegment :: Span.RenderedStrings -> WipFieldsReparametrisedCompositeCurveSegment -> Parts.FieldsReparametrisedCompositeCurveSegment
renderFieldsReparametrisedCompositeCurveSegment _ value = value

type WipFieldsReplicateFeature = Parts.FieldsReplicateFeature
renderFieldsReplicateFeature :: Span.RenderedStrings -> WipFieldsReplicateFeature -> Parts.FieldsReplicateFeature
renderFieldsReplicateFeature _ value = value

data WipFieldsRepresentation
  = WipFieldsRepresentation
      { name :: !(WipLabel)
      , items :: !(A.PrimArray (M.Ref (Domain.RepresentationItem)))
      , contextOfItems :: !(M.Ref (Domain.RepresentationContext))
      }

renderFieldsRepresentation :: Span.RenderedStrings -> WipFieldsRepresentation -> Parts.FieldsRepresentation
renderFieldsRepresentation strings (WipFieldsRepresentation field_name field_items field_contextOfItems) =
  Parts.FieldsRepresentation (renderLabel strings field_name) (field_items) (field_contextOfItems)

data WipFieldsRepresentationContext
  = WipFieldsRepresentationContext
      { contextIdentifier :: !(WipIdentifier)
      , contextType :: !(WipText)
      }

renderFieldsRepresentationContext :: Span.RenderedStrings -> WipFieldsRepresentationContext -> Parts.FieldsRepresentationContext
renderFieldsRepresentationContext strings (WipFieldsRepresentationContext field_contextIdentifier field_contextType) =
  Parts.FieldsRepresentationContext (renderIdentifier strings field_contextIdentifier) (renderText strings field_contextType)

data WipFieldsRepresentationItem
  = WipFieldsRepresentationItem
      { name :: !(WipLabel)
      }

renderFieldsRepresentationItem :: Span.RenderedStrings -> WipFieldsRepresentationItem -> Parts.FieldsRepresentationItem
renderFieldsRepresentationItem strings (WipFieldsRepresentationItem field_name) =
  Parts.FieldsRepresentationItem (renderLabel strings field_name)

type WipFieldsRepresentationMap = Parts.FieldsRepresentationMap
renderFieldsRepresentationMap :: Span.RenderedStrings -> WipFieldsRepresentationMap -> Parts.FieldsRepresentationMap
renderFieldsRepresentationMap _ value = value

data WipFieldsRepresentationRelationship
  = WipFieldsRepresentationRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , rep1 :: !(M.Ref (Domain.Representation))
      , rep2 :: !(C.Field (M.Ref (Domain.Representation)))
      }

renderFieldsRepresentationRelationship :: Span.RenderedStrings -> WipFieldsRepresentationRelationship -> Parts.FieldsRepresentationRelationship
renderFieldsRepresentationRelationship strings (WipFieldsRepresentationRelationship field_name field_description field_rep1 field_rep2) =
  Parts.FieldsRepresentationRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_rep1) (field_rep2)

type WipFieldsRepresentationRelationshipWithTransformation = Parts.FieldsRepresentationRelationshipWithTransformation
renderFieldsRepresentationRelationshipWithTransformation :: Span.RenderedStrings -> WipFieldsRepresentationRelationshipWithTransformation -> Parts.FieldsRepresentationRelationshipWithTransformation
renderFieldsRepresentationRelationshipWithTransformation _ value = value

type WipFieldsRequirementForActionResource = Parts.FieldsRequirementForActionResource
renderFieldsRequirementForActionResource :: Span.RenderedStrings -> WipFieldsRequirementForActionResource -> Parts.FieldsRequirementForActionResource
renderFieldsRequirementForActionResource _ value = value

data WipFieldsResourceProperty
  = WipFieldsResourceProperty
      { name :: !(WipLabel)
      , description :: !(WipText)
      , resource :: !(Domain.CharacterizedResourceDefinition)
      }

renderFieldsResourceProperty :: Span.RenderedStrings -> WipFieldsResourceProperty -> Parts.FieldsResourceProperty
renderFieldsResourceProperty strings (WipFieldsResourceProperty field_name field_description field_resource) =
  Parts.FieldsResourceProperty (renderLabel strings field_name) (renderText strings field_description) (field_resource)

data WipFieldsResourcePropertyRepresentation
  = WipFieldsResourcePropertyRepresentation
      { name :: !(WipLabel)
      , description :: !(WipText)
      , property :: !(M.Ref (Domain.ResourceProperty))
      , representation :: !(M.Ref (Domain.Representation))
      }

renderFieldsResourcePropertyRepresentation :: Span.RenderedStrings -> WipFieldsResourcePropertyRepresentation -> Parts.FieldsResourcePropertyRepresentation
renderFieldsResourcePropertyRepresentation strings (WipFieldsResourcePropertyRepresentation field_name field_description field_property field_representation) =
  Parts.FieldsResourcePropertyRepresentation (renderLabel strings field_name) (renderText strings field_description) (field_property) (field_representation)

data WipFieldsResourceRequirementType
  = WipFieldsResourceRequirementType
      { name :: !(WipLabel)
      , description :: !(WipText)
      }

renderFieldsResourceRequirementType :: Span.RenderedStrings -> WipFieldsResourceRequirementType -> Parts.FieldsResourceRequirementType
renderFieldsResourceRequirementType strings (WipFieldsResourceRequirementType field_name field_description) =
  Parts.FieldsResourceRequirementType (renderLabel strings field_name) (renderText strings field_description)

type WipFieldsResultingPath = Parts.FieldsResultingPath
renderFieldsResultingPath :: Span.RenderedStrings -> WipFieldsResultingPath -> Parts.FieldsResultingPath
renderFieldsResultingPath _ value = value

type WipFieldsRetention = Parts.FieldsRetention
renderFieldsRetention :: Span.RenderedStrings -> WipFieldsRetention -> Parts.FieldsRetention
renderFieldsRetention _ value = value

type WipFieldsRevolutePair = Parts.FieldsRevolutePair
renderFieldsRevolutePair :: Span.RenderedStrings -> WipFieldsRevolutePair -> Parts.FieldsRevolutePair
renderFieldsRevolutePair _ value = value

type WipFieldsRevolutePairRange = Parts.FieldsRevolutePairRange
renderFieldsRevolutePairRange :: Span.RenderedStrings -> WipFieldsRevolutePairRange -> Parts.FieldsRevolutePairRange
renderFieldsRevolutePairRange _ value = value

type WipFieldsRevolutePairValue = Parts.FieldsRevolutePairValue
renderFieldsRevolutePairValue :: Span.RenderedStrings -> WipFieldsRevolutePairValue -> Parts.FieldsRevolutePairValue
renderFieldsRevolutePairValue _ value = value

type WipFieldsRevolvedAreaSolid = Parts.FieldsRevolvedAreaSolid
renderFieldsRevolvedAreaSolid :: Span.RenderedStrings -> WipFieldsRevolvedAreaSolid -> Parts.FieldsRevolvedAreaSolid
renderFieldsRevolvedAreaSolid _ value = value

type WipFieldsRevolvedFaceSolid = Parts.FieldsRevolvedFaceSolid
renderFieldsRevolvedFaceSolid :: Span.RenderedStrings -> WipFieldsRevolvedFaceSolid -> Parts.FieldsRevolvedFaceSolid
renderFieldsRevolvedFaceSolid _ value = value

type WipFieldsRib = Parts.FieldsRib
renderFieldsRib :: Span.RenderedStrings -> WipFieldsRib -> Parts.FieldsRib
renderFieldsRib _ value = value

type WipFieldsRightAngularWedge = Parts.FieldsRightAngularWedge
renderFieldsRightAngularWedge :: Span.RenderedStrings -> WipFieldsRightAngularWedge -> Parts.FieldsRightAngularWedge
renderFieldsRightAngularWedge _ value = value

type WipFieldsRightCircularCone = Parts.FieldsRightCircularCone
renderFieldsRightCircularCone :: Span.RenderedStrings -> WipFieldsRightCircularCone -> Parts.FieldsRightCircularCone
renderFieldsRightCircularCone _ value = value

type WipFieldsRightCircularCylinder = Parts.FieldsRightCircularCylinder
renderFieldsRightCircularCylinder :: Span.RenderedStrings -> WipFieldsRightCircularCylinder -> Parts.FieldsRightCircularCylinder
renderFieldsRightCircularCylinder _ value = value

type WipFieldsRoleAssociation = Parts.FieldsRoleAssociation
renderFieldsRoleAssociation :: Span.RenderedStrings -> WipFieldsRoleAssociation -> Parts.FieldsRoleAssociation
renderFieldsRoleAssociation _ value = value

type WipFieldsRollingCurvePair = Parts.FieldsRollingCurvePair
renderFieldsRollingCurvePair :: Span.RenderedStrings -> WipFieldsRollingCurvePair -> Parts.FieldsRollingCurvePair
renderFieldsRollingCurvePair _ value = value

type WipFieldsRollingCurvePairValue = Parts.FieldsRollingCurvePairValue
renderFieldsRollingCurvePairValue :: Span.RenderedStrings -> WipFieldsRollingCurvePairValue -> Parts.FieldsRollingCurvePairValue
renderFieldsRollingCurvePairValue _ value = value

type WipFieldsRollingSurfacePair = Parts.FieldsRollingSurfacePair
renderFieldsRollingSurfacePair :: Span.RenderedStrings -> WipFieldsRollingSurfacePair -> Parts.FieldsRollingSurfacePair
renderFieldsRollingSurfacePair _ value = value

type WipFieldsRollingSurfacePairValue = Parts.FieldsRollingSurfacePairValue
renderFieldsRollingSurfacePairValue :: Span.RenderedStrings -> WipFieldsRollingSurfacePairValue -> Parts.FieldsRollingSurfacePairValue
renderFieldsRollingSurfacePairValue _ value = value

type WipFieldsRotationAboutDirection = Parts.FieldsRotationAboutDirection
renderFieldsRotationAboutDirection :: Span.RenderedStrings -> WipFieldsRotationAboutDirection -> Parts.FieldsRotationAboutDirection
renderFieldsRotationAboutDirection _ value = value

type WipFieldsRoundHole = Parts.FieldsRoundHole
renderFieldsRoundHole :: Span.RenderedStrings -> WipFieldsRoundHole -> Parts.FieldsRoundHole
renderFieldsRoundHole _ value = value

type WipFieldsRoundedUProfile = Parts.FieldsRoundedUProfile
renderFieldsRoundedUProfile :: Span.RenderedStrings -> WipFieldsRoundedUProfile -> Parts.FieldsRoundedUProfile
renderFieldsRoundedUProfile _ value = value

type WipFieldsRoundnessTolerance = Parts.FieldsRoundnessTolerance
renderFieldsRoundnessTolerance :: Span.RenderedStrings -> WipFieldsRoundnessTolerance -> Parts.FieldsRoundnessTolerance
renderFieldsRoundnessTolerance _ value = value

type WipFieldsRuledSurfaceSweptAreaSolid = Parts.FieldsRuledSurfaceSweptAreaSolid
renderFieldsRuledSurfaceSweptAreaSolid :: Span.RenderedStrings -> WipFieldsRuledSurfaceSweptAreaSolid -> Parts.FieldsRuledSurfaceSweptAreaSolid
renderFieldsRuledSurfaceSweptAreaSolid _ value = value

type WipFieldsRunoutZoneDefinition = Parts.FieldsRunoutZoneDefinition
renderFieldsRunoutZoneDefinition :: Span.RenderedStrings -> WipFieldsRunoutZoneDefinition -> Parts.FieldsRunoutZoneDefinition
renderFieldsRunoutZoneDefinition _ value = value

type WipFieldsRunoutZoneOrientation = Parts.FieldsRunoutZoneOrientation
renderFieldsRunoutZoneOrientation :: Span.RenderedStrings -> WipFieldsRunoutZoneOrientation -> Parts.FieldsRunoutZoneOrientation
renderFieldsRunoutZoneOrientation _ value = value

type WipFieldsRunoutZoneOrientationReferenceDirection = Parts.FieldsRunoutZoneOrientationReferenceDirection
renderFieldsRunoutZoneOrientationReferenceDirection :: Span.RenderedStrings -> WipFieldsRunoutZoneOrientationReferenceDirection -> Parts.FieldsRunoutZoneOrientationReferenceDirection
renderFieldsRunoutZoneOrientationReferenceDirection _ value = value

type WipFieldsScrewPair = Parts.FieldsScrewPair
renderFieldsScrewPair :: Span.RenderedStrings -> WipFieldsScrewPair -> Parts.FieldsScrewPair
renderFieldsScrewPair _ value = value

type WipFieldsScrewPairRange = Parts.FieldsScrewPairRange
renderFieldsScrewPairRange :: Span.RenderedStrings -> WipFieldsScrewPairRange -> Parts.FieldsScrewPairRange
renderFieldsScrewPairRange _ value = value

type WipFieldsScrewPairValue = Parts.FieldsScrewPairValue
renderFieldsScrewPairValue :: Span.RenderedStrings -> WipFieldsScrewPairValue -> Parts.FieldsScrewPairValue
renderFieldsScrewPairValue _ value = value

type WipFieldsSeamCurve = Parts.FieldsSeamCurve
renderFieldsSeamCurve :: Span.RenderedStrings -> WipFieldsSeamCurve -> Parts.FieldsSeamCurve
renderFieldsSeamCurve _ value = value

type WipFieldsSeamEdge = Parts.FieldsSeamEdge
renderFieldsSeamEdge :: Span.RenderedStrings -> WipFieldsSeamEdge -> Parts.FieldsSeamEdge
renderFieldsSeamEdge _ value = value

data WipFieldsSecurityClassification
  = WipFieldsSecurityClassification
      { name :: !(WipLabel)
      , purpose :: !(WipText)
      , securityLevel :: !(M.Ref (Domain.SecurityClassificationLevel))
      }

renderFieldsSecurityClassification :: Span.RenderedStrings -> WipFieldsSecurityClassification -> Parts.FieldsSecurityClassification
renderFieldsSecurityClassification strings (WipFieldsSecurityClassification field_name field_purpose field_securityLevel) =
  Parts.FieldsSecurityClassification (renderLabel strings field_name) (renderText strings field_purpose) (field_securityLevel)

type WipFieldsSecurityClassificationAssignment = Parts.FieldsSecurityClassificationAssignment
renderFieldsSecurityClassificationAssignment :: Span.RenderedStrings -> WipFieldsSecurityClassificationAssignment -> Parts.FieldsSecurityClassificationAssignment
renderFieldsSecurityClassificationAssignment _ value = value

data WipFieldsSecurityClassificationLevel
  = WipFieldsSecurityClassificationLevel
      { name :: !(WipLabel)
      }

renderFieldsSecurityClassificationLevel :: Span.RenderedStrings -> WipFieldsSecurityClassificationLevel -> Parts.FieldsSecurityClassificationLevel
renderFieldsSecurityClassificationLevel strings (WipFieldsSecurityClassificationLevel field_name) =
  Parts.FieldsSecurityClassificationLevel (renderLabel strings field_name)

data WipFieldsSerialNumberedEffectivity
  = WipFieldsSerialNumberedEffectivity
      { effectivityStartId :: !(WipIdentifier)
      , effectivityEndId :: !(P.Maybe (WipIdentifier))
      }

renderFieldsSerialNumberedEffectivity :: Span.RenderedStrings -> WipFieldsSerialNumberedEffectivity -> Parts.FieldsSerialNumberedEffectivity
renderFieldsSerialNumberedEffectivity strings (WipFieldsSerialNumberedEffectivity field_effectivityStartId field_effectivityEndId) =
  Parts.FieldsSerialNumberedEffectivity (renderIdentifier strings field_effectivityStartId) (case field_effectivityEndId of { Nothing -> Nothing; Just present -> Just (renderIdentifier strings present) })

data WipFieldsShapeAspect
  = WipFieldsShapeAspect
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , ofShape :: !(M.Ref (Domain.ProductDefinitionShape))
      , productDefinitional :: !(M.Logical)
      }

renderFieldsShapeAspect :: Span.RenderedStrings -> WipFieldsShapeAspect -> Parts.FieldsShapeAspect
renderFieldsShapeAspect strings (WipFieldsShapeAspect field_name field_description field_ofShape field_productDefinitional) =
  Parts.FieldsShapeAspect (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_ofShape) (field_productDefinitional)

type WipFieldsShapeAspectAssociativity = Parts.FieldsShapeAspectAssociativity
renderFieldsShapeAspectAssociativity :: Span.RenderedStrings -> WipFieldsShapeAspectAssociativity -> Parts.FieldsShapeAspectAssociativity
renderFieldsShapeAspectAssociativity _ value = value

type WipFieldsShapeAspectDerivingRelationship = Parts.FieldsShapeAspectDerivingRelationship
renderFieldsShapeAspectDerivingRelationship :: Span.RenderedStrings -> WipFieldsShapeAspectDerivingRelationship -> Parts.FieldsShapeAspectDerivingRelationship
renderFieldsShapeAspectDerivingRelationship _ value = value

data WipFieldsShapeAspectRelationship
  = WipFieldsShapeAspectRelationship
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      , relatedShapeAspect :: !(M.Ref (Domain.ShapeAspect))
      }

renderFieldsShapeAspectRelationship :: Span.RenderedStrings -> WipFieldsShapeAspectRelationship -> Parts.FieldsShapeAspectRelationship
renderFieldsShapeAspectRelationship strings (WipFieldsShapeAspectRelationship field_name field_description field_relatingShapeAspect field_relatedShapeAspect) =
  Parts.FieldsShapeAspectRelationship (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingShapeAspect) (field_relatedShapeAspect)

type WipFieldsShapeAspectTransition = Parts.FieldsShapeAspectTransition
renderFieldsShapeAspectTransition :: Span.RenderedStrings -> WipFieldsShapeAspectTransition -> Parts.FieldsShapeAspectTransition
renderFieldsShapeAspectTransition _ value = value

type WipFieldsShapeDefiningRelationship = Parts.FieldsShapeDefiningRelationship
renderFieldsShapeDefiningRelationship :: Span.RenderedStrings -> WipFieldsShapeDefiningRelationship -> Parts.FieldsShapeDefiningRelationship
renderFieldsShapeDefiningRelationship _ value = value

type WipFieldsShapeDefinitionRepresentation = Parts.FieldsShapeDefinitionRepresentation
renderFieldsShapeDefinitionRepresentation :: Span.RenderedStrings -> WipFieldsShapeDefinitionRepresentation -> Parts.FieldsShapeDefinitionRepresentation
renderFieldsShapeDefinitionRepresentation _ value = value

type WipFieldsShapeDimensionRepresentation = Parts.FieldsShapeDimensionRepresentation
renderFieldsShapeDimensionRepresentation :: Span.RenderedStrings -> WipFieldsShapeDimensionRepresentation -> Parts.FieldsShapeDimensionRepresentation
renderFieldsShapeDimensionRepresentation _ value = value

type WipFieldsShapeRepresentation = Parts.FieldsShapeRepresentation
renderFieldsShapeRepresentation :: Span.RenderedStrings -> WipFieldsShapeRepresentation -> Parts.FieldsShapeRepresentation
renderFieldsShapeRepresentation _ value = value

type WipFieldsShapeRepresentationRelationship = Parts.FieldsShapeRepresentationRelationship
renderFieldsShapeRepresentationRelationship :: Span.RenderedStrings -> WipFieldsShapeRepresentationRelationship -> Parts.FieldsShapeRepresentationRelationship
renderFieldsShapeRepresentationRelationship _ value = value

type WipFieldsShapeRepresentationWithParameters = Parts.FieldsShapeRepresentationWithParameters
renderFieldsShapeRepresentationWithParameters :: Span.RenderedStrings -> WipFieldsShapeRepresentationWithParameters -> Parts.FieldsShapeRepresentationWithParameters
renderFieldsShapeRepresentationWithParameters _ value = value

type WipFieldsShellBasedSurfaceModel = Parts.FieldsShellBasedSurfaceModel
renderFieldsShellBasedSurfaceModel :: Span.RenderedStrings -> WipFieldsShellBasedSurfaceModel -> Parts.FieldsShellBasedSurfaceModel
renderFieldsShellBasedSurfaceModel _ value = value

type WipFieldsSiUnit = Parts.FieldsSiUnit
renderFieldsSiUnit :: Span.RenderedStrings -> WipFieldsSiUnit -> Parts.FieldsSiUnit
renderFieldsSiUnit _ value = value

type WipFieldsSimpleBooleanExpression = Parts.FieldsSimpleBooleanExpression
renderFieldsSimpleBooleanExpression :: Span.RenderedStrings -> WipFieldsSimpleBooleanExpression -> Parts.FieldsSimpleBooleanExpression
renderFieldsSimpleBooleanExpression _ value = value

type WipFieldsSimpleGenericExpression = Parts.FieldsSimpleGenericExpression
renderFieldsSimpleGenericExpression :: Span.RenderedStrings -> WipFieldsSimpleGenericExpression -> Parts.FieldsSimpleGenericExpression
renderFieldsSimpleGenericExpression _ value = value

type WipFieldsSimpleNumericExpression = Parts.FieldsSimpleNumericExpression
renderFieldsSimpleNumericExpression :: Span.RenderedStrings -> WipFieldsSimpleNumericExpression -> Parts.FieldsSimpleNumericExpression
renderFieldsSimpleNumericExpression _ value = value

type WipFieldsSimplePairRange = Parts.FieldsSimplePairRange
renderFieldsSimplePairRange :: Span.RenderedStrings -> WipFieldsSimplePairRange -> Parts.FieldsSimplePairRange
renderFieldsSimplePairRange _ value = value

type WipFieldsSimpleStringExpression = Parts.FieldsSimpleStringExpression
renderFieldsSimpleStringExpression :: Span.RenderedStrings -> WipFieldsSimpleStringExpression -> Parts.FieldsSimpleStringExpression
renderFieldsSimpleStringExpression _ value = value

type WipFieldsSinFunction = Parts.FieldsSinFunction
renderFieldsSinFunction :: Span.RenderedStrings -> WipFieldsSinFunction -> Parts.FieldsSinFunction
renderFieldsSinFunction _ value = value

type WipFieldsSlashExpression = Parts.FieldsSlashExpression
renderFieldsSlashExpression :: Span.RenderedStrings -> WipFieldsSlashExpression -> Parts.FieldsSlashExpression
renderFieldsSlashExpression _ value = value

type WipFieldsSlidingCurvePair = Parts.FieldsSlidingCurvePair
renderFieldsSlidingCurvePair :: Span.RenderedStrings -> WipFieldsSlidingCurvePair -> Parts.FieldsSlidingCurvePair
renderFieldsSlidingCurvePair _ value = value

type WipFieldsSlidingCurvePairValue = Parts.FieldsSlidingCurvePairValue
renderFieldsSlidingCurvePairValue :: Span.RenderedStrings -> WipFieldsSlidingCurvePairValue -> Parts.FieldsSlidingCurvePairValue
renderFieldsSlidingCurvePairValue _ value = value

type WipFieldsSlidingSurfacePair = Parts.FieldsSlidingSurfacePair
renderFieldsSlidingSurfacePair :: Span.RenderedStrings -> WipFieldsSlidingSurfacePair -> Parts.FieldsSlidingSurfacePair
renderFieldsSlidingSurfacePair _ value = value

type WipFieldsSlidingSurfacePairValue = Parts.FieldsSlidingSurfacePairValue
renderFieldsSlidingSurfacePairValue :: Span.RenderedStrings -> WipFieldsSlidingSurfacePairValue -> Parts.FieldsSlidingSurfacePairValue
renderFieldsSlidingSurfacePairValue _ value = value

type WipFieldsSlot = Parts.FieldsSlot
renderFieldsSlot :: Span.RenderedStrings -> WipFieldsSlot -> Parts.FieldsSlot
renderFieldsSlot _ value = value

type WipFieldsSlotEnd = Parts.FieldsSlotEnd
renderFieldsSlotEnd :: Span.RenderedStrings -> WipFieldsSlotEnd -> Parts.FieldsSlotEnd
renderFieldsSlotEnd _ value = value

type WipFieldsSolidAngleMeasureWithUnit = Parts.FieldsSolidAngleMeasureWithUnit
renderFieldsSolidAngleMeasureWithUnit :: Span.RenderedStrings -> WipFieldsSolidAngleMeasureWithUnit -> Parts.FieldsSolidAngleMeasureWithUnit
renderFieldsSolidAngleMeasureWithUnit _ value = value

type WipFieldsSolidAngleUnit = Parts.FieldsSolidAngleUnit
renderFieldsSolidAngleUnit :: Span.RenderedStrings -> WipFieldsSolidAngleUnit -> Parts.FieldsSolidAngleUnit
renderFieldsSolidAngleUnit _ value = value

type WipFieldsSolidModel = Parts.FieldsSolidModel
renderFieldsSolidModel :: Span.RenderedStrings -> WipFieldsSolidModel -> Parts.FieldsSolidModel
renderFieldsSolidModel _ value = value

type WipFieldsSolidReplica = Parts.FieldsSolidReplica
renderFieldsSolidReplica :: Span.RenderedStrings -> WipFieldsSolidReplica -> Parts.FieldsSolidReplica
renderFieldsSolidReplica _ value = value

type WipFieldsSpecifiedHigherUsageOccurrence = Parts.FieldsSpecifiedHigherUsageOccurrence
renderFieldsSpecifiedHigherUsageOccurrence :: Span.RenderedStrings -> WipFieldsSpecifiedHigherUsageOccurrence -> Parts.FieldsSpecifiedHigherUsageOccurrence
renderFieldsSpecifiedHigherUsageOccurrence _ value = value

type WipFieldsSphere = Parts.FieldsSphere
renderFieldsSphere :: Span.RenderedStrings -> WipFieldsSphere -> Parts.FieldsSphere
renderFieldsSphere _ value = value

type WipFieldsSphericalPair = Parts.FieldsSphericalPair
renderFieldsSphericalPair :: Span.RenderedStrings -> WipFieldsSphericalPair -> Parts.FieldsSphericalPair
renderFieldsSphericalPair _ value = value

type WipFieldsSphericalPairRange = Parts.FieldsSphericalPairRange
renderFieldsSphericalPairRange :: Span.RenderedStrings -> WipFieldsSphericalPairRange -> Parts.FieldsSphericalPairRange
renderFieldsSphericalPairRange _ value = value

type WipFieldsSphericalPairValue = Parts.FieldsSphericalPairValue
renderFieldsSphericalPairValue :: Span.RenderedStrings -> WipFieldsSphericalPairValue -> Parts.FieldsSphericalPairValue
renderFieldsSphericalPairValue _ value = value

type WipFieldsSphericalSurface = Parts.FieldsSphericalSurface
renderFieldsSphericalSurface :: Span.RenderedStrings -> WipFieldsSphericalSurface -> Parts.FieldsSphericalSurface
renderFieldsSphericalSurface _ value = value

type WipFieldsSqlMappableDefinedFunction = Parts.FieldsSqlMappableDefinedFunction
renderFieldsSqlMappableDefinedFunction :: Span.RenderedStrings -> WipFieldsSqlMappableDefinedFunction -> Parts.FieldsSqlMappableDefinedFunction
renderFieldsSqlMappableDefinedFunction _ value = value

type WipFieldsSquareRootFunction = Parts.FieldsSquareRootFunction
renderFieldsSquareRootFunction :: Span.RenderedStrings -> WipFieldsSquareRootFunction -> Parts.FieldsSquareRootFunction
renderFieldsSquareRootFunction _ value = value

type WipFieldsSquareUProfile = Parts.FieldsSquareUProfile
renderFieldsSquareUProfile :: Span.RenderedStrings -> WipFieldsSquareUProfile -> Parts.FieldsSquareUProfile
renderFieldsSquareUProfile _ value = value

type WipFieldsStandardUncertainty = Parts.FieldsStandardUncertainty
renderFieldsStandardUncertainty :: Span.RenderedStrings -> WipFieldsStandardUncertainty -> Parts.FieldsStandardUncertainty
renderFieldsStandardUncertainty _ value = value

type WipFieldsStraightnessTolerance = Parts.FieldsStraightnessTolerance
renderFieldsStraightnessTolerance :: Span.RenderedStrings -> WipFieldsStraightnessTolerance -> Parts.FieldsStraightnessTolerance
renderFieldsStraightnessTolerance _ value = value

type WipFieldsStringDefinedFunction = Parts.FieldsStringDefinedFunction
renderFieldsStringDefinedFunction :: Span.RenderedStrings -> WipFieldsStringDefinedFunction -> Parts.FieldsStringDefinedFunction
renderFieldsStringDefinedFunction _ value = value

type WipFieldsStringExpression = Parts.FieldsStringExpression
renderFieldsStringExpression :: Span.RenderedStrings -> WipFieldsStringExpression -> Parts.FieldsStringExpression
renderFieldsStringExpression _ value = value

data WipFieldsStringLiteral
  = WipFieldsStringLiteral
      { theValue :: !(Span.TextValueSpan)
      }

renderFieldsStringLiteral :: Span.RenderedStrings -> WipFieldsStringLiteral -> Parts.FieldsStringLiteral
renderFieldsStringLiteral strings (WipFieldsStringLiteral field_theValue) =
  Parts.FieldsStringLiteral (Span.renderTextValue strings field_theValue)

type WipFieldsStringVariable = Parts.FieldsStringVariable
renderFieldsStringVariable :: Span.RenderedStrings -> WipFieldsStringVariable -> Parts.FieldsStringVariable
renderFieldsStringVariable _ value = value

type WipFieldsStructuredDimensionCallout = Parts.FieldsStructuredDimensionCallout
renderFieldsStructuredDimensionCallout :: Span.RenderedStrings -> WipFieldsStructuredDimensionCallout -> Parts.FieldsStructuredDimensionCallout
renderFieldsStructuredDimensionCallout _ value = value

type WipFieldsStyledItem = Parts.FieldsStyledItem
renderFieldsStyledItem :: Span.RenderedStrings -> WipFieldsStyledItem -> Parts.FieldsStyledItem
renderFieldsStyledItem _ value = value

type WipFieldsSubedge = Parts.FieldsSubedge
renderFieldsSubedge :: Span.RenderedStrings -> WipFieldsSubedge -> Parts.FieldsSubedge
renderFieldsSubedge _ value = value

type WipFieldsSubface = Parts.FieldsSubface
renderFieldsSubface :: Span.RenderedStrings -> WipFieldsSubface -> Parts.FieldsSubface
renderFieldsSubface _ value = value

type WipFieldsSubstringExpression = Parts.FieldsSubstringExpression
renderFieldsSubstringExpression :: Span.RenderedStrings -> WipFieldsSubstringExpression -> Parts.FieldsSubstringExpression
renderFieldsSubstringExpression _ value = value

type WipFieldsSurface = Parts.FieldsSurface
renderFieldsSurface :: Span.RenderedStrings -> WipFieldsSurface -> Parts.FieldsSurface
renderFieldsSurface _ value = value

type WipFieldsSurfaceConditionCallout = Parts.FieldsSurfaceConditionCallout
renderFieldsSurfaceConditionCallout :: Span.RenderedStrings -> WipFieldsSurfaceConditionCallout -> Parts.FieldsSurfaceConditionCallout
renderFieldsSurfaceConditionCallout _ value = value

type WipFieldsSurfaceCurve = Parts.FieldsSurfaceCurve
renderFieldsSurfaceCurve :: Span.RenderedStrings -> WipFieldsSurfaceCurve -> Parts.FieldsSurfaceCurve
renderFieldsSurfaceCurve _ value = value

type WipFieldsSurfaceCurveSweptAreaSolid = Parts.FieldsSurfaceCurveSweptAreaSolid
renderFieldsSurfaceCurveSweptAreaSolid :: Span.RenderedStrings -> WipFieldsSurfaceCurveSweptAreaSolid -> Parts.FieldsSurfaceCurveSweptAreaSolid
renderFieldsSurfaceCurveSweptAreaSolid _ value = value

type WipFieldsSurfaceOfLinearExtrusion = Parts.FieldsSurfaceOfLinearExtrusion
renderFieldsSurfaceOfLinearExtrusion :: Span.RenderedStrings -> WipFieldsSurfaceOfLinearExtrusion -> Parts.FieldsSurfaceOfLinearExtrusion
renderFieldsSurfaceOfLinearExtrusion _ value = value

type WipFieldsSurfaceOfRevolution = Parts.FieldsSurfaceOfRevolution
renderFieldsSurfaceOfRevolution :: Span.RenderedStrings -> WipFieldsSurfaceOfRevolution -> Parts.FieldsSurfaceOfRevolution
renderFieldsSurfaceOfRevolution _ value = value

type WipFieldsSurfacePair = Parts.FieldsSurfacePair
renderFieldsSurfacePair :: Span.RenderedStrings -> WipFieldsSurfacePair -> Parts.FieldsSurfacePair
renderFieldsSurfacePair _ value = value

type WipFieldsSurfacePairRange = Parts.FieldsSurfacePairRange
renderFieldsSurfacePairRange :: Span.RenderedStrings -> WipFieldsSurfacePairRange -> Parts.FieldsSurfacePairRange
renderFieldsSurfacePairRange _ value = value

type WipFieldsSurfacePatch = Parts.FieldsSurfacePatch
renderFieldsSurfacePatch :: Span.RenderedStrings -> WipFieldsSurfacePatch -> Parts.FieldsSurfacePatch
renderFieldsSurfacePatch _ value = value

type WipFieldsSurfaceProfileTolerance = Parts.FieldsSurfaceProfileTolerance
renderFieldsSurfaceProfileTolerance :: Span.RenderedStrings -> WipFieldsSurfaceProfileTolerance -> Parts.FieldsSurfaceProfileTolerance
renderFieldsSurfaceProfileTolerance _ value = value

type WipFieldsSurfaceRenderingProperties = Parts.FieldsSurfaceRenderingProperties
renderFieldsSurfaceRenderingProperties :: Span.RenderedStrings -> WipFieldsSurfaceRenderingProperties -> Parts.FieldsSurfaceRenderingProperties
renderFieldsSurfaceRenderingProperties _ value = value

type WipFieldsSurfaceReplica = Parts.FieldsSurfaceReplica
renderFieldsSurfaceReplica :: Span.RenderedStrings -> WipFieldsSurfaceReplica -> Parts.FieldsSurfaceReplica
renderFieldsSurfaceReplica _ value = value

data WipFieldsSurfaceSideStyle
  = WipFieldsSurfaceSideStyle
      { name :: !(WipLabel)
      , styles :: !(S.SmallArray (Domain.SurfaceStyleElementSelect))
      }

renderFieldsSurfaceSideStyle :: Span.RenderedStrings -> WipFieldsSurfaceSideStyle -> Parts.FieldsSurfaceSideStyle
renderFieldsSurfaceSideStyle strings (WipFieldsSurfaceSideStyle field_name field_styles) =
  Parts.FieldsSurfaceSideStyle (renderLabel strings field_name) (field_styles)

type WipFieldsSurfaceStyleBoundary = Parts.FieldsSurfaceStyleBoundary
renderFieldsSurfaceStyleBoundary :: Span.RenderedStrings -> WipFieldsSurfaceStyleBoundary -> Parts.FieldsSurfaceStyleBoundary
renderFieldsSurfaceStyleBoundary _ value = value

type WipFieldsSurfaceStyleControlGrid = Parts.FieldsSurfaceStyleControlGrid
renderFieldsSurfaceStyleControlGrid :: Span.RenderedStrings -> WipFieldsSurfaceStyleControlGrid -> Parts.FieldsSurfaceStyleControlGrid
renderFieldsSurfaceStyleControlGrid _ value = value

type WipFieldsSurfaceStyleFillArea = Parts.FieldsSurfaceStyleFillArea
renderFieldsSurfaceStyleFillArea :: Span.RenderedStrings -> WipFieldsSurfaceStyleFillArea -> Parts.FieldsSurfaceStyleFillArea
renderFieldsSurfaceStyleFillArea _ value = value

type WipFieldsSurfaceStyleParameterLine = Parts.FieldsSurfaceStyleParameterLine
renderFieldsSurfaceStyleParameterLine :: Span.RenderedStrings -> WipFieldsSurfaceStyleParameterLine -> Parts.FieldsSurfaceStyleParameterLine
renderFieldsSurfaceStyleParameterLine _ value = value

type WipFieldsSurfaceStyleReflectanceAmbient = Parts.FieldsSurfaceStyleReflectanceAmbient
renderFieldsSurfaceStyleReflectanceAmbient :: Span.RenderedStrings -> WipFieldsSurfaceStyleReflectanceAmbient -> Parts.FieldsSurfaceStyleReflectanceAmbient
renderFieldsSurfaceStyleReflectanceAmbient _ value = value

type WipFieldsSurfaceStyleReflectanceAmbientDiffuse = Parts.FieldsSurfaceStyleReflectanceAmbientDiffuse
renderFieldsSurfaceStyleReflectanceAmbientDiffuse :: Span.RenderedStrings -> WipFieldsSurfaceStyleReflectanceAmbientDiffuse -> Parts.FieldsSurfaceStyleReflectanceAmbientDiffuse
renderFieldsSurfaceStyleReflectanceAmbientDiffuse _ value = value

type WipFieldsSurfaceStyleReflectanceAmbientDiffuseSpecular = Parts.FieldsSurfaceStyleReflectanceAmbientDiffuseSpecular
renderFieldsSurfaceStyleReflectanceAmbientDiffuseSpecular :: Span.RenderedStrings -> WipFieldsSurfaceStyleReflectanceAmbientDiffuseSpecular -> Parts.FieldsSurfaceStyleReflectanceAmbientDiffuseSpecular
renderFieldsSurfaceStyleReflectanceAmbientDiffuseSpecular _ value = value

type WipFieldsSurfaceStyleRendering = Parts.FieldsSurfaceStyleRendering
renderFieldsSurfaceStyleRendering :: Span.RenderedStrings -> WipFieldsSurfaceStyleRendering -> Parts.FieldsSurfaceStyleRendering
renderFieldsSurfaceStyleRendering _ value = value

type WipFieldsSurfaceStyleRenderingWithProperties = Parts.FieldsSurfaceStyleRenderingWithProperties
renderFieldsSurfaceStyleRenderingWithProperties :: Span.RenderedStrings -> WipFieldsSurfaceStyleRenderingWithProperties -> Parts.FieldsSurfaceStyleRenderingWithProperties
renderFieldsSurfaceStyleRenderingWithProperties _ value = value

type WipFieldsSurfaceStyleSegmentationCurve = Parts.FieldsSurfaceStyleSegmentationCurve
renderFieldsSurfaceStyleSegmentationCurve :: Span.RenderedStrings -> WipFieldsSurfaceStyleSegmentationCurve -> Parts.FieldsSurfaceStyleSegmentationCurve
renderFieldsSurfaceStyleSegmentationCurve _ value = value

type WipFieldsSurfaceStyleSilhouette = Parts.FieldsSurfaceStyleSilhouette
renderFieldsSurfaceStyleSilhouette :: Span.RenderedStrings -> WipFieldsSurfaceStyleSilhouette -> Parts.FieldsSurfaceStyleSilhouette
renderFieldsSurfaceStyleSilhouette _ value = value

type WipFieldsSurfaceStyleTransparent = Parts.FieldsSurfaceStyleTransparent
renderFieldsSurfaceStyleTransparent :: Span.RenderedStrings -> WipFieldsSurfaceStyleTransparent -> Parts.FieldsSurfaceStyleTransparent
renderFieldsSurfaceStyleTransparent _ value = value

type WipFieldsSurfaceStyleUsage = Parts.FieldsSurfaceStyleUsage
renderFieldsSurfaceStyleUsage :: Span.RenderedStrings -> WipFieldsSurfaceStyleUsage -> Parts.FieldsSurfaceStyleUsage
renderFieldsSurfaceStyleUsage _ value = value

type WipFieldsSurfaceTextureRepresentation = Parts.FieldsSurfaceTextureRepresentation
renderFieldsSurfaceTextureRepresentation :: Span.RenderedStrings -> WipFieldsSurfaceTextureRepresentation -> Parts.FieldsSurfaceTextureRepresentation
renderFieldsSurfaceTextureRepresentation _ value = value

type WipFieldsSweptAreaSolid = Parts.FieldsSweptAreaSolid
renderFieldsSweptAreaSolid :: Span.RenderedStrings -> WipFieldsSweptAreaSolid -> Parts.FieldsSweptAreaSolid
renderFieldsSweptAreaSolid _ value = value

type WipFieldsSweptDiskSolid = Parts.FieldsSweptDiskSolid
renderFieldsSweptDiskSolid :: Span.RenderedStrings -> WipFieldsSweptDiskSolid -> Parts.FieldsSweptDiskSolid
renderFieldsSweptDiskSolid _ value = value

type WipFieldsSweptFaceSolid = Parts.FieldsSweptFaceSolid
renderFieldsSweptFaceSolid :: Span.RenderedStrings -> WipFieldsSweptFaceSolid -> Parts.FieldsSweptFaceSolid
renderFieldsSweptFaceSolid _ value = value

type WipFieldsSweptSurface = Parts.FieldsSweptSurface
renderFieldsSweptSurface :: Span.RenderedStrings -> WipFieldsSweptSurface -> Parts.FieldsSweptSurface
renderFieldsSweptSurface _ value = value

type WipFieldsSymbolColour = Parts.FieldsSymbolColour
renderFieldsSymbolColour :: Span.RenderedStrings -> WipFieldsSymbolColour -> Parts.FieldsSymbolColour
renderFieldsSymbolColour _ value = value

type WipFieldsSymbolRepresentation = Parts.FieldsSymbolRepresentation
renderFieldsSymbolRepresentation :: Span.RenderedStrings -> WipFieldsSymbolRepresentation -> Parts.FieldsSymbolRepresentation
renderFieldsSymbolRepresentation _ value = value

type WipFieldsSymbolRepresentationMap = Parts.FieldsSymbolRepresentationMap
renderFieldsSymbolRepresentationMap :: Span.RenderedStrings -> WipFieldsSymbolRepresentationMap -> Parts.FieldsSymbolRepresentationMap
renderFieldsSymbolRepresentationMap _ value = value

data WipFieldsSymbolStyle
  = WipFieldsSymbolStyle
      { name :: !(WipLabel)
      , styleOfSymbol :: !(Domain.SymbolStyleSelect)
      }

renderFieldsSymbolStyle :: Span.RenderedStrings -> WipFieldsSymbolStyle -> Parts.FieldsSymbolStyle
renderFieldsSymbolStyle strings (WipFieldsSymbolStyle field_name field_styleOfSymbol) =
  Parts.FieldsSymbolStyle (renderLabel strings field_name) (field_styleOfSymbol)

type WipFieldsSymbolTarget = Parts.FieldsSymbolTarget
renderFieldsSymbolTarget :: Span.RenderedStrings -> WipFieldsSymbolTarget -> Parts.FieldsSymbolTarget
renderFieldsSymbolTarget _ value = value

type WipFieldsSymmetricShapeAspect = Parts.FieldsSymmetricShapeAspect
renderFieldsSymmetricShapeAspect :: Span.RenderedStrings -> WipFieldsSymmetricShapeAspect -> Parts.FieldsSymmetricShapeAspect
renderFieldsSymmetricShapeAspect _ value = value

type WipFieldsSymmetryTolerance = Parts.FieldsSymmetryTolerance
renderFieldsSymmetryTolerance :: Span.RenderedStrings -> WipFieldsSymmetryTolerance -> Parts.FieldsSymmetryTolerance
renderFieldsSymmetryTolerance _ value = value

type WipFieldsTactileAppearanceRepresentation = Parts.FieldsTactileAppearanceRepresentation
renderFieldsTactileAppearanceRepresentation :: Span.RenderedStrings -> WipFieldsTactileAppearanceRepresentation -> Parts.FieldsTactileAppearanceRepresentation
renderFieldsTactileAppearanceRepresentation _ value = value

type WipFieldsTanFunction = Parts.FieldsTanFunction
renderFieldsTanFunction :: Span.RenderedStrings -> WipFieldsTanFunction -> Parts.FieldsTanFunction
renderFieldsTanFunction _ value = value

type WipFieldsTangent = Parts.FieldsTangent
renderFieldsTangent :: Span.RenderedStrings -> WipFieldsTangent -> Parts.FieldsTangent
renderFieldsTangent _ value = value

type WipFieldsTaper = Parts.FieldsTaper
renderFieldsTaper :: Span.RenderedStrings -> WipFieldsTaper -> Parts.FieldsTaper
renderFieldsTaper _ value = value

type WipFieldsTeeProfile = Parts.FieldsTeeProfile
renderFieldsTeeProfile :: Span.RenderedStrings -> WipFieldsTeeProfile -> Parts.FieldsTeeProfile
renderFieldsTeeProfile _ value = value

type WipFieldsTerminatorSymbol = Parts.FieldsTerminatorSymbol
renderFieldsTerminatorSymbol :: Span.RenderedStrings -> WipFieldsTerminatorSymbol -> Parts.FieldsTerminatorSymbol
renderFieldsTerminatorSymbol _ value = value

data WipFieldsTextLiteral
  = WipFieldsTextLiteral
      { literal :: !(WipPresentableText)
      , placement :: !(Domain.Axis2Placement)
      , alignment :: !(WipTextAlignment)
      , path :: !(Domain.TextPath)
      , font :: !(Domain.FontSelect)
      }

renderFieldsTextLiteral :: Span.RenderedStrings -> WipFieldsTextLiteral -> Parts.FieldsTextLiteral
renderFieldsTextLiteral strings (WipFieldsTextLiteral field_literal field_placement field_alignment field_path field_font) =
  Parts.FieldsTextLiteral (renderPresentableText strings field_literal) (field_placement) (renderTextAlignment strings field_alignment) (field_path) (field_font)

type WipFieldsTextLiteralWithAssociatedCurves = Parts.FieldsTextLiteralWithAssociatedCurves
renderFieldsTextLiteralWithAssociatedCurves :: Span.RenderedStrings -> WipFieldsTextLiteralWithAssociatedCurves -> Parts.FieldsTextLiteralWithAssociatedCurves
renderFieldsTextLiteralWithAssociatedCurves _ value = value

type WipFieldsTextLiteralWithBlankingBox = Parts.FieldsTextLiteralWithBlankingBox
renderFieldsTextLiteralWithBlankingBox :: Span.RenderedStrings -> WipFieldsTextLiteralWithBlankingBox -> Parts.FieldsTextLiteralWithBlankingBox
renderFieldsTextLiteralWithBlankingBox _ value = value

data WipFieldsTextLiteralWithDelineation
  = WipFieldsTextLiteralWithDelineation
      { delineation :: !(WipTextDelineation)
      }

renderFieldsTextLiteralWithDelineation :: Span.RenderedStrings -> WipFieldsTextLiteralWithDelineation -> Parts.FieldsTextLiteralWithDelineation
renderFieldsTextLiteralWithDelineation strings (WipFieldsTextLiteralWithDelineation field_delineation) =
  Parts.FieldsTextLiteralWithDelineation (renderTextDelineation strings field_delineation)

type WipFieldsTextLiteralWithExtent = Parts.FieldsTextLiteralWithExtent
renderFieldsTextLiteralWithExtent :: Span.RenderedStrings -> WipFieldsTextLiteralWithExtent -> Parts.FieldsTextLiteralWithExtent
renderFieldsTextLiteralWithExtent _ value = value

type WipFieldsTextStringRepresentation = Parts.FieldsTextStringRepresentation
renderFieldsTextStringRepresentation :: Span.RenderedStrings -> WipFieldsTextStringRepresentation -> Parts.FieldsTextStringRepresentation
renderFieldsTextStringRepresentation _ value = value

data WipFieldsTextStyle
  = WipFieldsTextStyle
      { name :: !(WipLabel)
      , characterAppearance :: !(Domain.CharacterStyleSelect)
      }

renderFieldsTextStyle :: Span.RenderedStrings -> WipFieldsTextStyle -> Parts.FieldsTextStyle
renderFieldsTextStyle strings (WipFieldsTextStyle field_name field_characterAppearance) =
  Parts.FieldsTextStyle (renderLabel strings field_name) (field_characterAppearance)

type WipFieldsTextStyleForDefinedFont = Parts.FieldsTextStyleForDefinedFont
renderFieldsTextStyleForDefinedFont :: Span.RenderedStrings -> WipFieldsTextStyleForDefinedFont -> Parts.FieldsTextStyleForDefinedFont
renderFieldsTextStyleForDefinedFont _ value = value

type WipFieldsTextStyleWithBoxCharacteristics = Parts.FieldsTextStyleWithBoxCharacteristics
renderFieldsTextStyleWithBoxCharacteristics :: Span.RenderedStrings -> WipFieldsTextStyleWithBoxCharacteristics -> Parts.FieldsTextStyleWithBoxCharacteristics
renderFieldsTextStyleWithBoxCharacteristics _ value = value

type WipFieldsTextStyleWithMirror = Parts.FieldsTextStyleWithMirror
renderFieldsTextStyleWithMirror :: Span.RenderedStrings -> WipFieldsTextStyleWithMirror -> Parts.FieldsTextStyleWithMirror
renderFieldsTextStyleWithMirror _ value = value

data WipFieldsTextStyleWithSpacing
  = WipFieldsTextStyleWithSpacing
      { characterSpacing :: !(WipCharacterSpacingSelect)
      }

renderFieldsTextStyleWithSpacing :: Span.RenderedStrings -> WipFieldsTextStyleWithSpacing -> Parts.FieldsTextStyleWithSpacing
renderFieldsTextStyleWithSpacing strings (WipFieldsTextStyleWithSpacing field_characterSpacing) =
  Parts.FieldsTextStyleWithSpacing (renderCharacterSpacingSelect strings field_characterSpacing)

type WipFieldsThermodynamicTemperatureMeasureWithUnit = Parts.FieldsThermodynamicTemperatureMeasureWithUnit
renderFieldsThermodynamicTemperatureMeasureWithUnit :: Span.RenderedStrings -> WipFieldsThermodynamicTemperatureMeasureWithUnit -> Parts.FieldsThermodynamicTemperatureMeasureWithUnit
renderFieldsThermodynamicTemperatureMeasureWithUnit _ value = value

type WipFieldsThermodynamicTemperatureUnit = Parts.FieldsThermodynamicTemperatureUnit
renderFieldsThermodynamicTemperatureUnit :: Span.RenderedStrings -> WipFieldsThermodynamicTemperatureUnit -> Parts.FieldsThermodynamicTemperatureUnit
renderFieldsThermodynamicTemperatureUnit _ value = value

type WipFieldsThread = Parts.FieldsThread
renderFieldsThread :: Span.RenderedStrings -> WipFieldsThread -> Parts.FieldsThread
renderFieldsThread _ value = value

data WipFieldsTimeInterval
  = WipFieldsTimeInterval
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsTimeInterval :: Span.RenderedStrings -> WipFieldsTimeInterval -> Parts.FieldsTimeInterval
renderFieldsTimeInterval strings (WipFieldsTimeInterval field_id field_name field_description) =
  Parts.FieldsTimeInterval (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsTimeIntervalAssignment = Parts.FieldsTimeIntervalAssignment
renderFieldsTimeIntervalAssignment :: Span.RenderedStrings -> WipFieldsTimeIntervalAssignment -> Parts.FieldsTimeIntervalAssignment
renderFieldsTimeIntervalAssignment _ value = value

type WipFieldsTimeIntervalBasedEffectivity = Parts.FieldsTimeIntervalBasedEffectivity
renderFieldsTimeIntervalBasedEffectivity :: Span.RenderedStrings -> WipFieldsTimeIntervalBasedEffectivity -> Parts.FieldsTimeIntervalBasedEffectivity
renderFieldsTimeIntervalBasedEffectivity _ value = value

data WipFieldsTimeIntervalRole
  = WipFieldsTimeIntervalRole
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsTimeIntervalRole :: Span.RenderedStrings -> WipFieldsTimeIntervalRole -> Parts.FieldsTimeIntervalRole
renderFieldsTimeIntervalRole strings (WipFieldsTimeIntervalRole field_name field_description) =
  Parts.FieldsTimeIntervalRole (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

type WipFieldsTimeIntervalWithBounds = Parts.FieldsTimeIntervalWithBounds
renderFieldsTimeIntervalWithBounds :: Span.RenderedStrings -> WipFieldsTimeIntervalWithBounds -> Parts.FieldsTimeIntervalWithBounds
renderFieldsTimeIntervalWithBounds _ value = value

type WipFieldsTimeMeasureWithUnit = Parts.FieldsTimeMeasureWithUnit
renderFieldsTimeMeasureWithUnit :: Span.RenderedStrings -> WipFieldsTimeMeasureWithUnit -> Parts.FieldsTimeMeasureWithUnit
renderFieldsTimeMeasureWithUnit _ value = value

type WipFieldsTimeUnit = Parts.FieldsTimeUnit
renderFieldsTimeUnit :: Span.RenderedStrings -> WipFieldsTimeUnit -> Parts.FieldsTimeUnit
renderFieldsTimeUnit _ value = value

type WipFieldsToleranceValue = Parts.FieldsToleranceValue
renderFieldsToleranceValue :: Span.RenderedStrings -> WipFieldsToleranceValue -> Parts.FieldsToleranceValue
renderFieldsToleranceValue _ value = value

type WipFieldsToleranceZone = Parts.FieldsToleranceZone
renderFieldsToleranceZone :: Span.RenderedStrings -> WipFieldsToleranceZone -> Parts.FieldsToleranceZone
renderFieldsToleranceZone _ value = value

type WipFieldsToleranceZoneDefinition = Parts.FieldsToleranceZoneDefinition
renderFieldsToleranceZoneDefinition :: Span.RenderedStrings -> WipFieldsToleranceZoneDefinition -> Parts.FieldsToleranceZoneDefinition
renderFieldsToleranceZoneDefinition _ value = value

data WipFieldsToleranceZoneForm
  = WipFieldsToleranceZoneForm
      { name :: !(WipLabel)
      }

renderFieldsToleranceZoneForm :: Span.RenderedStrings -> WipFieldsToleranceZoneForm -> Parts.FieldsToleranceZoneForm
renderFieldsToleranceZoneForm strings (WipFieldsToleranceZoneForm field_name) =
  Parts.FieldsToleranceZoneForm (renderLabel strings field_name)

type WipFieldsTopologicalRepresentationItem = Parts.FieldsTopologicalRepresentationItem
renderFieldsTopologicalRepresentationItem :: Span.RenderedStrings -> WipFieldsTopologicalRepresentationItem -> Parts.FieldsTopologicalRepresentationItem
renderFieldsTopologicalRepresentationItem _ value = value

type WipFieldsToroidalSurface = Parts.FieldsToroidalSurface
renderFieldsToroidalSurface :: Span.RenderedStrings -> WipFieldsToroidalSurface -> Parts.FieldsToroidalSurface
renderFieldsToroidalSurface _ value = value

type WipFieldsTorus = Parts.FieldsTorus
renderFieldsTorus :: Span.RenderedStrings -> WipFieldsTorus -> Parts.FieldsTorus
renderFieldsTorus _ value = value

type WipFieldsTotalRunoutTolerance = Parts.FieldsTotalRunoutTolerance
renderFieldsTotalRunoutTolerance :: Span.RenderedStrings -> WipFieldsTotalRunoutTolerance -> Parts.FieldsTotalRunoutTolerance
renderFieldsTotalRunoutTolerance _ value = value

type WipFieldsTransitionFeature = Parts.FieldsTransitionFeature
renderFieldsTransitionFeature :: Span.RenderedStrings -> WipFieldsTransitionFeature -> Parts.FieldsTransitionFeature
renderFieldsTransitionFeature _ value = value

type WipFieldsTrimmedCurve = Parts.FieldsTrimmedCurve
renderFieldsTrimmedCurve :: Span.RenderedStrings -> WipFieldsTrimmedCurve -> Parts.FieldsTrimmedCurve
renderFieldsTrimmedCurve _ value = value

type WipFieldsTwoDirectionRepeatFactor = Parts.FieldsTwoDirectionRepeatFactor
renderFieldsTwoDirectionRepeatFactor :: Span.RenderedStrings -> WipFieldsTwoDirectionRepeatFactor -> Parts.FieldsTwoDirectionRepeatFactor
renderFieldsTwoDirectionRepeatFactor _ value = value

data WipFieldsTypeQualifier
  = WipFieldsTypeQualifier
      { name :: !(WipLabel)
      }

renderFieldsTypeQualifier :: Span.RenderedStrings -> WipFieldsTypeQualifier -> Parts.FieldsTypeQualifier
renderFieldsTypeQualifier strings (WipFieldsTypeQualifier field_name) =
  Parts.FieldsTypeQualifier (renderLabel strings field_name)

type WipFieldsUnaryBooleanExpression = Parts.FieldsUnaryBooleanExpression
renderFieldsUnaryBooleanExpression :: Span.RenderedStrings -> WipFieldsUnaryBooleanExpression -> Parts.FieldsUnaryBooleanExpression
renderFieldsUnaryBooleanExpression _ value = value

type WipFieldsUnaryFunctionCall = Parts.FieldsUnaryFunctionCall
renderFieldsUnaryFunctionCall :: Span.RenderedStrings -> WipFieldsUnaryFunctionCall -> Parts.FieldsUnaryFunctionCall
renderFieldsUnaryFunctionCall _ value = value

type WipFieldsUnaryGenericExpression = Parts.FieldsUnaryGenericExpression
renderFieldsUnaryGenericExpression :: Span.RenderedStrings -> WipFieldsUnaryGenericExpression -> Parts.FieldsUnaryGenericExpression
renderFieldsUnaryGenericExpression _ value = value

type WipFieldsUnaryNumericExpression = Parts.FieldsUnaryNumericExpression
renderFieldsUnaryNumericExpression :: Span.RenderedStrings -> WipFieldsUnaryNumericExpression -> Parts.FieldsUnaryNumericExpression
renderFieldsUnaryNumericExpression _ value = value

type WipFieldsUncertaintyAssignedRepresentation = Parts.FieldsUncertaintyAssignedRepresentation
renderFieldsUncertaintyAssignedRepresentation :: Span.RenderedStrings -> WipFieldsUncertaintyAssignedRepresentation -> Parts.FieldsUncertaintyAssignedRepresentation
renderFieldsUncertaintyAssignedRepresentation _ value = value

data WipFieldsUncertaintyMeasureWithUnit
  = WipFieldsUncertaintyMeasureWithUnit
      { name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsUncertaintyMeasureWithUnit :: Span.RenderedStrings -> WipFieldsUncertaintyMeasureWithUnit -> Parts.FieldsUncertaintyMeasureWithUnit
renderFieldsUncertaintyMeasureWithUnit strings (WipFieldsUncertaintyMeasureWithUnit field_name field_description) =
  Parts.FieldsUncertaintyMeasureWithUnit (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsUncertaintyQualifier
  = WipFieldsUncertaintyQualifier
      { measureName :: !(WipLabel)
      , description :: !(WipText)
      }

renderFieldsUncertaintyQualifier :: Span.RenderedStrings -> WipFieldsUncertaintyQualifier -> Parts.FieldsUncertaintyQualifier
renderFieldsUncertaintyQualifier strings (WipFieldsUncertaintyQualifier field_measureName field_description) =
  Parts.FieldsUncertaintyQualifier (renderLabel strings field_measureName) (renderText strings field_description)

type WipFieldsUnconstrainedPair = Parts.FieldsUnconstrainedPair
renderFieldsUnconstrainedPair :: Span.RenderedStrings -> WipFieldsUnconstrainedPair -> Parts.FieldsUnconstrainedPair
renderFieldsUnconstrainedPair _ value = value

type WipFieldsUnconstrainedPairValue = Parts.FieldsUnconstrainedPairValue
renderFieldsUnconstrainedPairValue :: Span.RenderedStrings -> WipFieldsUnconstrainedPairValue -> Parts.FieldsUnconstrainedPairValue
renderFieldsUnconstrainedPairValue _ value = value

type WipFieldsUniformCurve = Parts.FieldsUniformCurve
renderFieldsUniformCurve :: Span.RenderedStrings -> WipFieldsUniformCurve -> Parts.FieldsUniformCurve
renderFieldsUniformCurve _ value = value

type WipFieldsUniformSurface = Parts.FieldsUniformSurface
renderFieldsUniformSurface :: Span.RenderedStrings -> WipFieldsUniformSurface -> Parts.FieldsUniformSurface
renderFieldsUniformSurface _ value = value

type WipFieldsUniversalPair = Parts.FieldsUniversalPair
renderFieldsUniversalPair :: Span.RenderedStrings -> WipFieldsUniversalPair -> Parts.FieldsUniversalPair
renderFieldsUniversalPair _ value = value

type WipFieldsUniversalPairRange = Parts.FieldsUniversalPairRange
renderFieldsUniversalPairRange :: Span.RenderedStrings -> WipFieldsUniversalPairRange -> Parts.FieldsUniversalPairRange
renderFieldsUniversalPairRange _ value = value

type WipFieldsUniversalPairValue = Parts.FieldsUniversalPairValue
renderFieldsUniversalPairValue :: Span.RenderedStrings -> WipFieldsUniversalPairValue -> Parts.FieldsUniversalPairValue
renderFieldsUniversalPairValue _ value = value

type WipFieldsValueFunction = Parts.FieldsValueFunction
renderFieldsValueFunction :: Span.RenderedStrings -> WipFieldsValueFunction -> Parts.FieldsValueFunction
renderFieldsValueFunction _ value = value

type WipFieldsValueRange = Parts.FieldsValueRange
renderFieldsValueRange :: Span.RenderedStrings -> WipFieldsValueRange -> Parts.FieldsValueRange
renderFieldsValueRange _ value = value

data WipFieldsValueRepresentationItem
  = WipFieldsValueRepresentationItem
      { valueComponent :: !(WipMeasureValue)
      }

renderFieldsValueRepresentationItem :: Span.RenderedStrings -> WipFieldsValueRepresentationItem -> Parts.FieldsValueRepresentationItem
renderFieldsValueRepresentationItem strings (WipFieldsValueRepresentationItem field_valueComponent) =
  Parts.FieldsValueRepresentationItem (renderMeasureValue strings field_valueComponent)

type WipFieldsVariable = Parts.FieldsVariable
renderFieldsVariable :: Span.RenderedStrings -> WipFieldsVariable -> Parts.FieldsVariable
renderFieldsVariable _ value = value

type WipFieldsVariableSemantics = Parts.FieldsVariableSemantics
renderFieldsVariableSemantics :: Span.RenderedStrings -> WipFieldsVariableSemantics -> Parts.FieldsVariableSemantics
renderFieldsVariableSemantics _ value = value

type WipFieldsVector = Parts.FieldsVector
renderFieldsVector :: Span.RenderedStrings -> WipFieldsVector -> Parts.FieldsVector
renderFieldsVector _ value = value

type WipFieldsVectorStyle = Parts.FieldsVectorStyle
renderFieldsVectorStyle :: Span.RenderedStrings -> WipFieldsVectorStyle -> Parts.FieldsVectorStyle
renderFieldsVectorStyle _ value = value

type WipFieldsVeeProfile = Parts.FieldsVeeProfile
renderFieldsVeeProfile :: Span.RenderedStrings -> WipFieldsVeeProfile -> Parts.FieldsVeeProfile
renderFieldsVeeProfile _ value = value

data WipFieldsVersionedActionRequest
  = WipFieldsVersionedActionRequest
      { id :: !(WipIdentifier)
      , version :: !(WipLabel)
      , purpose :: !(WipText)
      , description :: !(P.Maybe (WipText))
      }

renderFieldsVersionedActionRequest :: Span.RenderedStrings -> WipFieldsVersionedActionRequest -> Parts.FieldsVersionedActionRequest
renderFieldsVersionedActionRequest strings (WipFieldsVersionedActionRequest field_id field_version field_purpose field_description) =
  Parts.FieldsVersionedActionRequest (renderIdentifier strings field_id) (renderLabel strings field_version) (renderText strings field_purpose) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) })

data WipFieldsVersionedActionRequestRelationship
  = WipFieldsVersionedActionRequestRelationship
      { id :: !(WipIdentifier)
      , name :: !(WipLabel)
      , description :: !(P.Maybe (WipText))
      , relatingVersionedActionRequest :: !(M.Ref (Domain.VersionedActionRequest))
      , relatedVersionedActionRequest :: !(M.Ref (Domain.VersionedActionRequest))
      }

renderFieldsVersionedActionRequestRelationship :: Span.RenderedStrings -> WipFieldsVersionedActionRequestRelationship -> Parts.FieldsVersionedActionRequestRelationship
renderFieldsVersionedActionRequestRelationship strings (WipFieldsVersionedActionRequestRelationship field_id field_name field_description field_relatingVersionedActionRequest field_relatedVersionedActionRequest) =
  Parts.FieldsVersionedActionRequestRelationship (renderIdentifier strings field_id) (renderLabel strings field_name) (case field_description of { Nothing -> Nothing; Just present -> Just (renderText strings present) }) (field_relatingVersionedActionRequest) (field_relatedVersionedActionRequest)

type WipFieldsVertex = Parts.FieldsVertex
renderFieldsVertex :: Span.RenderedStrings -> WipFieldsVertex -> Parts.FieldsVertex
renderFieldsVertex _ value = value

type WipFieldsVertexLoop = Parts.FieldsVertexLoop
renderFieldsVertexLoop :: Span.RenderedStrings -> WipFieldsVertexLoop -> Parts.FieldsVertexLoop
renderFieldsVertexLoop _ value = value

type WipFieldsVertexPoint = Parts.FieldsVertexPoint
renderFieldsVertexPoint :: Span.RenderedStrings -> WipFieldsVertexPoint -> Parts.FieldsVertexPoint
renderFieldsVertexPoint _ value = value

type WipFieldsViewVolume = Parts.FieldsViewVolume
renderFieldsViewVolume :: Span.RenderedStrings -> WipFieldsViewVolume -> Parts.FieldsViewVolume
renderFieldsViewVolume _ value = value

type WipFieldsVisualAppearanceRepresentation = Parts.FieldsVisualAppearanceRepresentation
renderFieldsVisualAppearanceRepresentation :: Span.RenderedStrings -> WipFieldsVisualAppearanceRepresentation -> Parts.FieldsVisualAppearanceRepresentation
renderFieldsVisualAppearanceRepresentation _ value = value

type WipFieldsVolumeMeasureWithUnit = Parts.FieldsVolumeMeasureWithUnit
renderFieldsVolumeMeasureWithUnit :: Span.RenderedStrings -> WipFieldsVolumeMeasureWithUnit -> Parts.FieldsVolumeMeasureWithUnit
renderFieldsVolumeMeasureWithUnit _ value = value

type WipFieldsVolumeUnit = Parts.FieldsVolumeUnit
renderFieldsVolumeUnit :: Span.RenderedStrings -> WipFieldsVolumeUnit -> Parts.FieldsVolumeUnit
renderFieldsVolumeUnit _ value = value

type WipFieldsXorExpression = Parts.FieldsXorExpression
renderFieldsXorExpression :: Span.RenderedStrings -> WipFieldsXorExpression -> Parts.FieldsXorExpression
renderFieldsXorExpression _ value = value

data WipFileDescription
  = WipFileDescription
      { descriptions :: !(S.SmallArray (Span.TextSpan))
      , implementationLevel :: !(Span.TextSpan)
      }

renderFileDescription :: Span.RenderedStrings -> WipFileDescription -> H.FileDescription
renderFileDescription strings (WipFileDescription field_descriptions field_implementationLevel) =
  H.FileDescription (renderArray2 strings field_descriptions) (Span.renderText strings field_implementationLevel)

data WipFileName
  = WipFileName
      { name :: !(Span.TextSpan)
      , timeStamp :: !(Span.TextSpan)
      , authors :: !(S.SmallArray (Span.TextSpan))
      , organizations :: !(S.SmallArray (Span.TextSpan))
      , preprocessorVersion :: !(Span.TextSpan)
      , originatingSystem :: !(Span.TextSpan)
      , authorization :: !(Span.TextSpan)
      }

renderFileName :: Span.RenderedStrings -> WipFileName -> H.FileName
renderFileName strings (WipFileName field_name field_timeStamp field_authors field_organizations field_preprocessorVersion field_originatingSystem field_authorization) =
  H.FileName (Span.renderText strings field_name) (Span.renderText strings field_timeStamp) (renderArray2 strings field_authors) (renderArray2 strings field_organizations) (Span.renderText strings field_preprocessorVersion) (Span.renderText strings field_originatingSystem) (Span.renderText strings field_authorization)

data WipHeader
  = WipHeader
      { fileDescription :: !(WipFileDescription)
      , fileName :: !(WipFileName)
      , fileSchema :: !(WipFileSchema)
      }

renderHeader :: Span.RenderedStrings -> WipHeader -> H.Header
renderHeader strings (WipHeader field_fileDescription field_fileName field_fileSchema) =
  H.Header (renderFileDescription strings field_fileDescription) (renderFileName strings field_fileName) (renderFileSchema strings field_fileSchema)

newtype WipFileSchema
  = WipFileSchema
      { fileSchemaValue :: (S.SmallArray (Span.TextSpan))
      }

renderFileSchema :: Span.RenderedStrings -> WipFileSchema -> H.FileSchema
renderFileSchema strings (WipFileSchema field_schemaIdentifiers) =
  H.FileSchema (renderArray2 strings field_schemaIdentifiers)

renderArray0 :: Span.RenderedStrings -> S.SmallArray (WipLabel) -> S.SmallArray (Domain.Label)
renderArray0 strings source = runST $ do
  let !count = S.sizeofSmallArray source
  target <- S.newSmallArray count (error "unwritten WIP render slot")
  let fill !index
        | index == count = S.unsafeFreezeSmallArray target
        | otherwise = do
            let !value = renderLabel strings (S.indexSmallArray source index)
            S.writeSmallArray target index value
            fill (index + 1)
  fill 0

renderArray1 :: Span.RenderedStrings -> S.SmallArray (WipLabel) -> S.SmallArray (Domain.Label)
renderArray1 strings source = runST $ do
  let !count = S.sizeofSmallArray source
  target <- S.newSmallArray count (error "unwritten WIP render slot")
  let fill !index
        | index == count = S.unsafeFreezeSmallArray target
        | otherwise = do
            let !value = renderLabel strings (S.indexSmallArray source index)
            S.writeSmallArray target index value
            fill (index + 1)
  fill 0

renderArray2 :: Span.RenderedStrings -> S.SmallArray (Span.TextSpan) -> S.SmallArray (T.Text)
renderArray2 strings source = runST $ do
  let !count = S.sizeofSmallArray source
  target <- S.newSmallArray count (error "unwritten WIP render slot")
  let fill !index
        | index == count = S.unsafeFreezeSmallArray target
        | otherwise = do
            let !value = Span.renderText strings (S.indexSmallArray source index)
            S.writeSmallArray target index value
            fill (index + 1)
  fill 0

